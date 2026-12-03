output "container_registry_name" {
  description = "Nom de l'Azure Container Registry"
  value       = azurerm_container_registry.app.name
}

output "container_registry_login_server" {
  description = "Serveur de connexion de l'Azure Container Registry"
  value       = azurerm_container_registry.app.login_server
}

output "photo_storage_account_name" {
  description = "Nom du compte Azure Storage pour les photos"
  value       = azurerm_storage_account.photos.name
}

output "key_vault_name" {
  description = "Nom du coffre Azure Key Vault des secrets applicatifs"
  value       = azurerm_key_vault.app.name
}

output "log_analytics_workspace_name" {
  description = "Nom du workspace Log Analytics utilisé par Container Apps"
  value       = azurerm_log_analytics_workspace.app.name
}

output "monitoring_workbook_id" {
  description = "ID du classeur de supervision Azure Monitor"
  value       = var.container_image == "" ? null : azurerm_application_insights_workbook.app[0].id
}

output "container_app_url" {
  description = "URL publique de l'application, une fois son image déployée"
  value       = var.container_image == "" ? null : "https://${azurerm_container_app.web[0].ingress[0].fqdn}"
}