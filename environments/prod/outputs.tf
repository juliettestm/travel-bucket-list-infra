# Affiche le nom de l'Azure Container Registry créé pour stocker les images Docker.
output "container_registry_name" {
  description = "Nom de l'Azure Container Registry"
  value       = azurerm_container_registry.app.name
}

# Affiche l'adresse du serveur de connexion de l'Azure Container Registry.
output "container_registry_login_server" {
  description = "Serveur de connexion de l'Azure Container Registry"
  value       = azurerm_container_registry.app.login_server
}

# Affiche le nom du compte Azure Storage utilisé pour stocker les photos.
output "photo_storage_account_name" {
  description = "Nom du compte Azure Storage pour les photos"
  value       = azurerm_storage_account.photos.name
}

# Affiche le nom du coffre Azure Key Vault contenant les secrets de l'application.
output "key_vault_name" {
  description = "Nom du coffre Azure Key Vault des secrets applicatifs"
  value       = azurerm_key_vault.app.name
}

# Affiche le nom de l'espace de travail Log Analytics utilisé pour la supervision.
output "log_analytics_workspace_name" {
  description = "Nom du workspace Log Analytics utilisé par Container Apps"
  value       = azurerm_log_analytics_workspace.app.name
}

# Affiche l'identifiant du classeur Azure Monitor s'il est créé.
output "monitoring_workbook_id" {
  description = "ID du classeur de supervision Azure Monitor"
  value       = var.container_image == "" ? null : azurerm_application_insights_workbook.app[0].id
}

# Affiche l'URL publique de l'application si une image de conteneur est configurée.
output "container_app_url" {
  description = "URL publique de l'application, une fois son image déployée"
  value       = var.container_image == "" ? null : "https://${azurerm_container_app.web[0].ingress[0].fqdn}"
}