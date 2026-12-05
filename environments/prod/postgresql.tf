# Création du serveur PostgreSQL Flexible Server sur Azure
resource "azurerm_postgresql_flexible_server" "main" {
  name                = "travel-bucket-list-db-26"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location

  version    = "16"
  sku_name   = "B_Standard_B2s"
  storage_mb = 32768
  zone       = "1"

  administrator_login    = var.postgresql_admin_login
  administrator_password = var.postgresql_admin_password

  backup_retention_days        = 7
  geo_redundant_backup_enabled = false

  public_network_access_enabled = false

  delegated_subnet_id = azurerm_subnet.postgresql.id
  private_dns_zone_id = azurerm_private_dns_zone.postgresql.id

  depends_on = [
    azurerm_private_dns_zone_virtual_network_link.postgresql,
    azurerm_subnet_network_security_group_association.postgresql
  ]

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création de la base de données "travel" sur le serveur PostgreSQL
resource "azurerm_postgresql_flexible_server_database" "travel" {
  name      = "travel"
  server_id = azurerm_postgresql_flexible_server.main.id
  charset   = "UTF8"
  collation = "en_US.utf8"
}
