# Récupération des informations du compte Azure actuellement authentifié, notamment le tenant et l'identifiant de l'utilisateur.
data "azurerm_client_config" "current" {}

# Génération dynamique du nom du coffre Azure Key Vault à partir de l'identifiant de souscription Azure.
locals {
  key_vault_name = "kvtravel${substr(lower(replace(var.subscription_id, "-", "")), 0, 16)}"
}

# Création d'un coffre Azure Key Vault pour stocker et protéger les secrets de l'application avec une gestion des accès basée sur RBAC.
resource "azurerm_key_vault" "app" {
  name                       = local.key_vault_name
  location                   = azurerm_resource_group.main.location
  resource_group_name        = azurerm_resource_group.main.name
  tenant_id                  = data.azurerm_client_config.current.tenant_id
  sku_name                   = "standard"
  rbac_authorization_enabled = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = true

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Attribution du rôle Key Vault Secrets User à l'identité managée afin de permettre à l'application de lire les secrets du coffre.
resource "azurerm_role_assignment" "container_app_key_vault_secrets_user" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_user_assigned_identity.container_app_acr.principal_id

  skip_service_principal_aad_check = true
}

# Attribution du rôle Key Vault Secrets Officer à l'identité Terraform afin de lui permettre de créer et gérer les secrets dans Key Vault.
resource "azurerm_role_assignment" "terraform_key_vault_secrets_officer" {
  scope                = azurerm_key_vault.app.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = data.azurerm_client_config.current.object_id
}

# Stockage de l'URL de connexion PostgreSQL dans Azure Key Vault afin de protéger les informations d'accès à la base de données.
resource "azurerm_key_vault_secret" "database_url" {
  name             = "database-url"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = local.database_url
  value_wo_version = var.database_url_secret_version

  depends_on = [
    azurerm_role_assignment.terraform_key_vault_secrets_officer
  ]
}

# Stockage de la clé secrète Flask dans Azure Key Vault afin de sécuriser les sessions et les mécanismes cryptographiques de l'application.
resource "azurerm_key_vault_secret" "flask_secret_key" {
  name             = "flask-secret-key"
  key_vault_id     = azurerm_key_vault.app.id
  value_wo         = var.flask_secret_key
  value_wo_version = var.flask_secret_key_version

  depends_on = [
    azurerm_role_assignment.terraform_key_vault_secrets_officer
  ]
}
