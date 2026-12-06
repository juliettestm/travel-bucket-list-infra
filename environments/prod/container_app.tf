# Définition des variables locales permettant de générer le nom du registre de conteneurs et l'URL de connexion à la base de données PostgreSQL.
locals {
  container_registry_name = "travel${lower(replace(var.subscription_id, "-", ""))}"
  database_url            = "postgresql+psycopg://${urlencode(var.postgresql_admin_login)}:${urlencode(var.postgresql_admin_password)}@${azurerm_postgresql_flexible_server.main.fqdn}:5432/${azurerm_postgresql_flexible_server_database.travel.name}?sslmode=require"
}

# Création d'un registre Azure Container Registry (ACR) pour stocker les images Docker de l'application.
resource "azurerm_container_registry" "app" {
  name                = local.container_registry_name
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Standard"
  admin_enabled       = false

  tags = merge(local.common_tags, {
    owner      = "Juliette"
    managed_by = "terraform"
  })
}

# Création d'une identité managée permettant à l'application de s'authentifier auprès des services Azure sans identifiants stockés.
resource "azurerm_user_assigned_identity" "container_app_acr" {
  name                = "id-travel-bucket-list-acr-pull"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  tags = merge(local.common_tags, {
    managed_by = "terraform"
  })
}

# Attribution du rôle AcrPull à l'identité managée afin de lui permettre de télécharger les images Docker depuis ACR.
resource "azurerm_role_assignment" "container_app_acr_pull" {
  scope                = azurerm_container_registry.app.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_user_assigned_identity.container_app_acr.principal_id

  skip_service_principal_aad_check = true
}

# Création de l'environnement Azure Container Apps pour héberger l'application et centraliser ses journaux dans Log Analytics.
resource "azurerm_container_app_environment" "main" {
  name                       = "cae-travel-bucket-list-prod"
  resource_group_name        = azurerm_resource_group.main.name
  location                   = azurerm_resource_group.main.location
  infrastructure_subnet_id   = azurerm_subnet.container_apps.id
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.app.id

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
    minimum_count         = 0
    maximum_count         = 0
  }

  tags = merge(local.common_tags, {
    managed_by = "terraform"
  })
}

<<<<<<< Updated upstream
# Déploiement conditionnel de l'application Travel Bucket List sur Azure Container Apps à partir d'une image Docker.
=======

>>>>>>> Stashed changes
resource "azurerm_container_app" "web" {
  count = var.container_image == "" ? 0 : 1

  name                         = "travel-bucket-list-app"
  resource_group_name          = azurerm_resource_group.main.name
  container_app_environment_id = azurerm_container_app_environment.main.id
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.container_app_acr.id]
  }

  registry {
    server   = azurerm_container_registry.app.login_server
    identity = azurerm_user_assigned_identity.container_app_acr.id
  }

  secret {
    name                = "database-url"
    key_vault_secret_id = azurerm_key_vault_secret.database_url.versionless_id
    identity            = azurerm_user_assigned_identity.container_app_acr.id
  }

  secret {
    name                = "flask-secret-key"
    key_vault_secret_id = azurerm_key_vault_secret.flask_secret_key.versionless_id
    identity            = azurerm_user_assigned_identity.container_app_acr.id
  }

  template {
    min_replicas = 0
    max_replicas = 1

    container {
      name   = "travel-bucket-list"
      image  = var.container_image
      cpu    = 0.5
      memory = "1Gi"

      env {
        name        = "DATABASE_URL"
        secret_name = "database-url"
      }

      env {
        name        = "SECRET_KEY"
        secret_name = "flask-secret-key"
      }

      env {
        name  = "AZURE_STORAGE_ACCOUNT_URL"
        value = "https://${azurerm_storage_account.photos.name}.blob.core.windows.net"
      }

      env {
        name  = "AZURE_STORAGE_CONTAINER"
        value = azurerm_storage_container.photos.name
      }

      env {
        name  = "AZURE_CLIENT_ID"
        value = azurerm_user_assigned_identity.container_app_acr.client_id
      }
    }
  }

  ingress {
    external_enabled = true
    target_port      = 5000

    traffic_weight {
      percentage      = 100
      latest_revision = true
    }
  }

  lifecycle {
    precondition {
      condition     = var.flask_secret_key != null && length(var.flask_secret_key) >= 32
      error_message = "Définis flask_secret_key (au moins 32 caractères) avant de déployer l'application."
    }
  }

  depends_on = [
    azurerm_role_assignment.container_app_acr_pull,
    azurerm_role_assignment.container_app_blob_data,
    azurerm_role_assignment.container_app_key_vault_secrets_user
  ]

  tags = merge(local.common_tags, {
    owner      = "Juliette"
    managed_by = "terraform"
  })
}

