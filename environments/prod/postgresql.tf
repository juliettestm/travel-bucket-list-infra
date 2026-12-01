
resource "azurerm_postgresql_flexible_server" "main" {
  name                = "travel-bucket-list-db-26"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  # PostgreSQL 16 - Configuration economique
  version    = "16"
  sku_name   = "B_Standard_B1ms"
  storage_mb = 32768

  # Authentification
  administrator_login    = var.postgresql_admin_login
  administrator_password = var.postgresql_admin_password

  # Sauvegardes
  backup_retention_days        = 7
  geo_redundant_backup_enabled = false

  # Reseau prive
  public_network_access_enabled = false
  delegated_subnet_id           = azurerm_subnet.postgresql.id
  private_dns_zone_id           = azurerm_private_dns_zone.postgresql.id

  depends_on = [
    azurerm_private_dns_zone_virtual_network_link.postgresql
  ]

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Base de donnees utilisee par Flask / SQLAlchemy
resource "azurerm_postgresql_flexible_server_database" "travel" {
  name      = "travel"
  server_id = azurerm_postgresql_flexible_server.main.id

  charset   = "UTF8"
  collation = "en_US.utf8"
}
