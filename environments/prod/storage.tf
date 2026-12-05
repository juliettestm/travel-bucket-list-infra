# Définition des variables locales réutilisables dans le projet
locals {
  photo_storage_name = "travelphotos${substr(sha256(var.subscription_id), 0, 8)}"
}

# Création du compte de stockage Azure destiné à conserver les photos
resource "azurerm_storage_account" "photos" {
  name                     = local.photo_storage_name
  resource_group_name      = azurerm_resource_group.main.name
  location                 = azurerm_resource_group.main.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"

  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
  default_to_oauth_authentication = true

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création d'un conteneur destiné à stocker les photos
resource "azurerm_storage_container" "photos" {
  name                  = "photos"
  storage_account_id    = azurerm_storage_account.photos.id
  container_access_type = "private"
}

# Attribution des droits d'accès au stockage à l'identité managée de l'application
resource "azurerm_role_assignment" "container_app_blob_data" {
  scope                = azurerm_storage_account.photos.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.container_app_acr.principal_id

  skip_service_principal_aad_check = true
}
