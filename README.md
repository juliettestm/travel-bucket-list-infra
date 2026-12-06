# Travel Bucket List — infrastructure Azure

Ce dépôt contient l'infrastructure Azure de l'application **Travel Bucket List**, gérée avec Terraform. La région de déploiement est `francecentral`.


## Application et architecture déployée

L'application Flask permet d'enregistrer des destinations, de les afficher sur une carte et d'associer des photos.

Container Apps fournit le point d'entrée public et le routage vers l'application. L'entrée est l'ingress managé de Container Apps. L'URL déployée est :

<https://travel-bucket-list-app.graymeadow-08b515f9.francecentral.azurecontainerapps.io>

| Domaine | Ressource et choix actuels |
| --- | --- |
| Groupe de ressources | `rg-travel-bucket-list-prod`, région `francecentral` |
| Réseau | VNet `10.0.0.0/16`; sous-réseau Container Apps `10.0.2.0/23`; sous-réseau PostgreSQL `10.0.1.0/24` |
| NSG | `nsg-postgresql-prod`, associé au sous-réseau PostgreSQL. Il autorise TCP `5432` depuis le sous-réseau Container Apps et le trafic PostgreSQL interne sur `5432`, puis refuse les autres flux entrants du VNet. Les sorties ne sont pas restreintes par ce NSG. |
| Calcul applicatif | Azure Container Apps, image Docker dans ACR, ingress externe, `0.5` vCPU, `1 GiB`, de 0 à 1 réplique |
| Base de données | Azure Database for PostgreSQL Flexible Server 16, SKU `B_Standard_B2s`, `32 GiB`, réseau privé, TLS, rétention de sauvegarde de 7 jours, sans sauvegarde géoredondante |
| Images | Azure Container Registry Standard, administrateur désactivé; l'application tire l'image avec une identité managée |
| Photos | Compte Blob Standard LRS et conteneur `photos` privé (pas d'accès anonyme); HTTPS/TLS 1.2, authentification par clé désactivée. Le compte n'est pas configuré avec un Private Endpoint. |
| Secrets | Key Vault Standard `kvtravel64a853243da34d00`, RBAC activé; secrets `database-url` et `flask-secret-key`. Container Apps les lit avec son identité managée. |
| Supervision | Log Analytics (quota `0.5 GiB`/jour, rétention de 30 jours), trois alertes Azure Monitor et un classeur |

Le compte Storage actuellement déployé est `travelphotos1216b432`; le nom du registre est calculé à partir de l'abonnement. PostgreSQL est le service de données et Container Apps exécute l'application.

## Statut par rapport au cahier des charges

| Exigence | État constaté |
| --- | --- |
| Deux solutions de stockage | Présentes : PostgreSQL pour les données métier et Blob Storage pour les photos. Réplication Blob LRS; aucune règle de cycle de vie n'est configurée. |
| Deux composants de calcul | Container Apps est présent. La qualification de PostgreSQL comme second composant de calcul. |
| VNet, deux sous-réseaux, NSG et entrée publique | VNet et deux sous-réseaux présents; NSG appliqué au sous-réseau PostgreSQL; ingress public managé Container Apps. |
| Identité managée et RBAC | Identité affectée à Container Apps avec `AcrPull` sur ACR, `Storage Blob Data Contributor` sur le compte de photos et `Key Vault Secrets User` sur Key Vault. |
| Azure Key Vault et secrets | Déployés. Le coffre contient `database-url` (URL PostgreSQL avec identifiants) et `flask-secret-key`; Container Apps les référence avec l'identité managée. L'identité Terraform a `Key Vault Secrets Officer` sur ce coffre. |
| Tags et gouvernance Azure Policy | Les tags `project`, `environment`, `owner`, `managed_by` et `contributor` sont centralisés dans Terraform et appliqués aux ressources compatibles. Une stratégie Azure Policy personnalisée, déployée par Terraform sur `rg-travel-bucket-list-prod`, audite la présence des quatre tags obligatoires. |
| Trois alertes et tableau de bord | Les alertes 5xx, latence et mémoire sont déployées et activées. Le classeur `Travel Bucket List - Supervision` est créé. L'arrivée de journaux dans Log Analytics a été vérifiée. |
| CI GitHub Actions | La CI applicative exécute des tests avec Docker Compose et PostgreSQL de test. La CI Terraform exécute `terraform fmt -check` et `terraform validate` sans accéder à Azure. Vérifier une première exécution réussie et configurer la protection de `main` dans les deux dépôts. |

La métrique Container Apps `ResponseTime` de l'alerte de latence peut être en préversion selon la région. Vérifier son émission dans Azure Monitor avant de la présenter comme testée.

## Organisation Terraform

Les ressources de production sont dans `environments/prod/`, regroupées par domaine : réseau, sécurité réseau, stockage, PostgreSQL, Key Vault, Container Apps, supervision, gouvernance (`locals.tf` et `policy.tf`), variables, providers et outputs. Les ressources Azure de production et la stratégie Azure Policy du projet sont déclarées dans Terraform.

Le backend distant est configuré dans `environments/prod/backend.tf` :

- groupe de ressources : `rg-travel-bucket-list-tfstate`;
- compte Storage : `sttravelbucketstate26`;
- conteneur : `tfstate`;
- clé : `prod.terraform.tfstate`;
- authentification Azure AD (`use_azuread_auth = true`); le verrouillage de l'état est assuré par le lease du Blob.

Ce backend doit exister avant `terraform init` et est séparé de l'infrastructure de production. L'identité Terraform doit disposer des droits de données Blob sur le backend, ainsi que des permissions Azure nécessaires pour créer les ressources et affectations RBAC. Le provider `Microsoft.App` doit être enregistré sur l'abonnement.

### Prérequis

- Azure CLI, Terraform `1.16.0` ou ultérieur et Docker Desktop;
- accès à l'abonnement Azure for Students et authentification par `az login`;
- accès en écriture au backend distant et permissions nécessaires sur le groupe de ressources;
- accès à ACR avec le rôle `AcrPush` pour publier une image.

Sélectionner le bon abonnement dans PowerShell :

```powershell
az login
az account set --subscription "<ID-abonnement>"
az account show --query id --output tsv
az provider show --namespace Microsoft.App --query registrationState --output tsv
```

### Secrets et fichiers locaux

Ne jamais ajouter de vrais mots de passe ou clés dans le dépôt. Les valeurs sensibles sont `postgresql_admin_password` et `flask_secret_key` (au moins 32 caractères). Les fournir localement comme variables d'environnement PowerShell `TF_VAR_postgresql_admin_password` et `TF_VAR_flask_secret_key`, ou par un mécanisme de secrets approuvé; ne pas les publier dans une PR ou dans le chat.

Le coffre déployé est `kvtravel64a853243da34d00`. Il contient `database-url` (l'URL PostgreSQL assemblée avec le login et le mot de passe) et `flask-secret-key`. L'identité managée de Container Apps possède le rôle `Key Vault Secrets User`; l'identité qui exécute Terraform possède `Key Vault Secrets Officer` sur ce coffre uniquement. Container Apps utilise des références Key Vault versionless pour lire les secrets.

Terraform écrit les valeurs dans Key Vault avec l'argument `value_wo`; les versions sont pilotées par `database_url_secret_version` et `flask_secret_key_version`. Les valeurs de ces ressources ne sont donc pas enregistrées dans l'état Terraform. Le mot de passe PostgreSQL reste toutefois utilisé par la ressource du serveur et peut être enregistré dans l'état.

Cela ne retire pas toutes les données sensibles de l'état : le mot de passe PostgreSQL est aussi utilisé par la ressource du serveur et peut y être enregistré. La migration ne nettoie pas non plus les anciennes versions de l'état qui contenaient les valeurs des secrets Container Apps. Protéger l'accès au backend distant. Avant de partager le dépôt, vérifier que les fichiers locaux `*.tfvars` ne sont pas suivis par Git et qu'aucun secret n'est présent dans l'historique; remplacer immédiatement tout secret exposé.

Le coffre utilise le RBAC, une rétention soft-delete de 7 jours et la protection contre la purge. Cette protection ne peut pas être désactivée après activation; après une destruction, Azure conserve le coffre supprimé et Terraform peut le récupérer lors d'une recréation avec le même nom.

### Déploiement depuis zéro

Le backend Terraform doit être créé séparément au préalable. Depuis la racine du dépôt infrastructure :

```powershell
Set-Location ".\environments\prod"
terraform init
terraform fmt -check
terraform validate
```

Configurer localement `subscription_id`, `postgresql_admin_login` et `container_image` dans le fichier de variables local. Fournir le mot de passe PostgreSQL et la clé Flask à Terraform. Pour le premier passage, laisser `container_image` vide; le coffre et ses secrets seront créés même si l'image de l'application n'est pas encore publiée.

Exemple PowerShell pour fournir les secrets sans les écrire dans un fichier versionné :

```powershell
$env:TF_VAR_postgresql_admin_password = Read-Host "Mot de passe PostgreSQL"
$env:TF_VAR_flask_secret_key = Read-Host "Clé Flask (32 caractères minimum)"
```

Les valeurs ne sont pas enregistrées dans l'historique des commandes PowerShell, mais restent accessibles dans l'environnement de cette session; ne partagez pas son écran et effacez-les après le déploiement avec `Remove-Item Env:TF_VAR_postgresql_admin_password, Env:TF_VAR_flask_secret_key`.

Après `terraform init`, créer d'abord le coffre et ses affectations RBAC. L'identité Azure utilisée doit pouvoir créer des affectations de rôles sur le coffre (par exemple `Owner` ou `User Access Administrator`).

```powershell
terraform plan "-target=azurerm_key_vault.app" "-target=azurerm_role_assignment.container_app_key_vault_secrets_user" "-target=azurerm_role_assignment.terraform_key_vault_secrets_officer"
terraform apply "-target=azurerm_key_vault.app" "-target=azurerm_role_assignment.container_app_key_vault_secrets_user" "-target=azurerm_role_assignment.terraform_key_vault_secrets_officer"
```

Attendre quelques minutes la propagation des rôles, puis lancer un plan complet et vérifier qu'il n'y a aucune destruction :

```powershell
terraform plan
terraform apply
terraform output -raw key_vault_name
terraform output -raw container_registry_name
terraform output -raw container_registry_login_server
```

Lire chaque plan avant de confirmer l'`apply`. Arrêter si Terraform propose de détruire ou remplacer PostgreSQL, le compte Blob ou une autre ressource contenant des données sans que cela soit intentionnel.

### Construire et publier l'image Docker

`az acr build` a échoué sur cet abonnement avec `TasksOperationsNotAllowed`. Construire l'image localement avec Docker Desktop, puis la pousser dans ACR. Depuis le dépôt de l'application :

```powershell
$registryName = "<nom obtenu avec terraform output>"
$loginServer = "<serveur obtenu avec terraform output>"
az acr login --name $registryName
docker build -t "${loginServer}/travel-bucket-list:v1" .
docker push "${loginServer}/travel-bucket-list:v1"
```

Après la publication, définir `container_image` dans la configuration locale :

```hcl
container_image = "<serveur-ACR>/travel-bucket-list:v1"
```

Fournir `flask_secret_key` localement, puis déployer et récupérer l'adresse :

```powershell
terraform fmt -check
terraform validate
terraform plan
terraform apply
terraform output -raw container_app_url
```

Pour une mise à jour ultérieure, publier une nouvelle version d'image, modifier `container_image`, puis refaire `plan` et `apply`. Ne pas vider cette variable sur une infrastructure déjà déployée : l'application et les ressources de supervision qui en dépendent seraient retirées.

Pour faire tourner un secret, fournir sa nouvelle valeur via la variable d'environnement correspondante et incrémenter `TF_VAR_database_url_secret_version` ou `TF_VAR_flask_secret_key_version`. La ressource Key Vault crée alors une nouvelle version; Container Apps utilise l'URI sans version et récupère automatiquement la version courante dans un délai pouvant aller jusqu'à 30 minutes, avec redémarrage des révisions actives qui l'utilisent.

### Vérifications après déploiement

1. Ouvrir l'URL de `terraform output -raw container_app_url`.
2. Tester la création et la lecture d'une destination pour vérifier PostgreSQL.
3. Tester un téléversement de photo et son affichage après actualisation pour vérifier Blob Storage.
4. Dans Azure Portal, vérifier le NSG `nsg-postgresql-prod` attaché à `snet-postgresql-prod`.
5. Vérifier l'arrivée de journaux et l'affichage du classeur de supervision.

## Gouvernance : tags et Azure Policy

Les tags communs sont définis dans `environments/prod/locals.tf` et réutilisés par les ressources qui prennent en charge les étiquettes. Les valeurs sont :

| Tag | Valeur / règle | Rôle |
| --- | --- | --- |
| `project` | `travel-bucket-list` | Identifier le projet |
| `environment` | `prod` | Identifier l'environnement |
| `managed_by` | `terraform` | Indiquer le mode de gestion |
| `owner` | `Titouan` par défaut, `Juliette` pour certaines ressources applicatives | Identifier le responsable |
| `contributor` | `Juliette, Titouan, Damia, Antoine` | Identifier les membres de l'équipe |

Les ressources compatibles reçoivent les tags via `merge(local.common_tags, {...})`, ce qui permet de surcharger `owner` selon le responsable. Certains types de ressources Azure, comme les affectations RBAC, ne prennent pas en charge les tags.

Le fichier `environments/prod/policy.tf` définit la stratégie personnalisée **Travel Bucket List - Required Tags** et son attribution **Travel Bucket List - Audit Required Tags** au groupe de ressources `rg-travel-bucket-list-prod`. Elle vérifie la présence des quatre tags obligatoires `environment`, `project`, `owner` et `managed_by` sur les ressources concernées.

L'effet **Audit** signale les ressources non conformes dans Azure Policy sans bloquer leur création ni modifier automatiquement leurs tags. Cette stratégie s'ajoute aux attributions héritées de l'abonnement Azure for Students, notamment **Allowed resource deployment regions** et **ASC Default**.

La première évaluation affichait **12 ressources conformes sur 16 (75 %)**. Quatre ressources ont ensuite été identifiées pour correction : l'environnement Container Apps, l'identité managée, la zone DNS privée PostgreSQL et son lien au VNet. Les tags manquants ont été ajoutés dans Terraform; le plan de correction indiquait `0 to add, 4 to change, 0 to destroy`. **Le taux final doit être lu dans Azure Policy après l'application des corrections et la réévaluation** : un plan seul ne démontre pas la conformité finale.

Pour consulter le résultat : **Portail Azure > Policy > Compliance > Travel Bucket List - Audit Required Tags**. Le détail de la stratégie permet de voir les ressources conformes et non conformes ainsi que les tags manquants.

## CI et tests

Le workflow de l'application, `travel-bucket-list-app/.github/workflows/ci.yml`, s'exécute sur `push` et `pull_request`. Il construit et lance l'application avec Docker Compose et PostgreSQL de test, attend une réponse HTTP, puis exécute :

```powershell
docker compose exec app python -m unittest discover -s tests -p test_app.py
```

Cette CI teste l'application avec une base de test conteneurisée; elle ne déploie pas l'application et ne teste pas le serveur PostgreSQL de production.

Le workflow Terraform de `.github/workflows/terraform.yml` s'exécute sur les pushes, les pull requests et manuellement depuis GitHub Actions. Il vérifie le formatage, initialise le provider sans utiliser le backend Azure, puis valide la configuration. Il ne planifie ni n'applique de changements et n'a besoin d'aucun secret Azure.

### Protéger la branche `main`

Dans **chacun des deux dépôts GitHub** (`travel-bucket-list-app` et `travel-bucket-list-infra`) :

1. Ouvrir **Settings > Branches** (ou **Rules > Rulesets**) et créer une règle ciblant `main`.
2. Activer l'obligation de créer une pull request avant fusion et l'obligation que les vérifications de statut réussissent.
3. Dans le dépôt de l'application, sélectionner le contrôle du job **Tests avec Docker et PostgreSQL**. Dans le dépôt infrastructure, sélectionner **Terraform fmt and validate**. Ces contrôles apparaissent après une première exécution réussie de chaque workflow.
4. Enregistrer la règle et vérifier qu'une pull request vers `main` attend bien le contrôle correspondant.

Pour un travail individuel, ne pas exiger d'approbation d'un autre réviseur si personne d'autre ne peut approuver les pull requests.

## Supervision

Terraform déploie :

- `alert-travel-bucket-list-http-5xx` : nombre de requêtes 5xx supérieur à zéro dans la fenêtre configurée;
- `alert-travel-bucket-list-response-time` : temps moyen supérieur à 2 000 ms;
- `alert-travel-bucket-list-memory` : mémoire moyenne supérieure à environ 80 % de la limite de 1 GiB;
- le classeur **Travel Bucket List - Supervision**, avec un graphique de volume des journaux sur 24 heures et un tableau des 100 journaux récents.

Dans le portail Azure, ouvrir **Surveiller > Alertes > Règles d'alerte** pour les alertes, ou le groupe de ressources `rg-travel-bucket-list-prod` puis **Classeurs > Classeurs** pour le classeur (pas l'onglet Galerie). L'état **Activé** indique que la règle surveille la métrique, pas qu'elle s'est déjà déclenchée.

Les journaux peuvent être contrôlés dans Log Analytics avec :

```kusto
ContainerAppConsoleLogs_CL
| where TimeGenerated > ago(24h)
| project TimeGenerated, ContainerAppName_s, RevisionName_s, Log_s
| order by TimeGenerated desc
| take 100
```

L'espace de travail limite l'ingestion à `0.5 GiB` par jour et conserve les données pendant 30 jours. Une ingestion supérieure aux quotas inclus peut être facturée.

## Coûts, sauvegarde et limites

Aucune estimation mensuelle vérifiée n'est fournie dans ce README. La préparer pour le rapport avec Azure Pricing Calculator et les coûts observés dans Cost Management : PostgreSQL `B_Standard_B2s`, ACR Standard, stockage Blob LRS, Container Apps, Log Analytics et sauvegardes. L'éligibilité Azure for Students et les coûts réels dépendent de l'abonnement, de la région, de l'utilisation et des quotas; vérifier que l'avantage ACR s'applique.

Les sauvegardes PostgreSQL ont une rétention de 7 jours et ne sont pas géoredondantes. Le Blob est configuré en LRS; aucune règle de cycle de vie n'est configurée. Container Apps peut descendre à zéro réplique, donc le premier accès après inactivité peut être plus lent.

## Suppression de l'infrastructure

**Attention : cette opération supprime l'application, la base PostgreSQL, le compte Blob et ses photos, ACR et les ressources de supervision. Exporter ce qui doit être conservé avant de continuer. Le backend Terraform de l'état est séparé et ne doit pas être supprimé avec cette commande.**

Depuis `environments/prod`, examiner d'abord le plan de destruction :

```powershell
terraform plan -destroy
terraform destroy
```

Confirmer uniquement après avoir vérifié les ressources et les données concernées.
