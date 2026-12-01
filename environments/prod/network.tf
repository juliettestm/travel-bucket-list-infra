
# ==========================================
# VIRTUAL NETWORK
# ==========================================

resource "azurerm_virtual_network" "main" {
  name                = "vnet-travel-bucket-list-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  address_space = ["10.0.0.0/16"]

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# ==========================================
# POSTGRESQL SUBNET
# ==========================================

resource "azurerm_subnet" "postgresql" {
  name                 = "snet-postgresql-prod"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = ["10.0.1.0/24"]

  delegation {
    name = "postgresql-delegation"

    service_delegation {
      name = "Microsoft.DBforPostgreSQL/flexibleServers"

      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action"
      ]
    }
  }
}

# ==========================================
# AZURE CONTAINER APPS SUBNET
# ==========================================

resource "azurerm_subnet" "container_apps" {
  name                 = "snet-container-apps-prod"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = ["10.0.2.0/23"]

  delegation {
    name = "container-apps-delegation"

    service_delegation {
      name = "Microsoft.App/environments"

      actions = [
        "Microsoft.Network/virtualNetworks/subnets/join/action"
      ]
    }
  }
}

# ==========================================
# PRIVATE DNS FOR POSTGRESQL
# ==========================================

resource "azurerm_private_dns_zone" "postgresql" {
  name                = "travel-bucket-list.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgresql" {
  name                  = "postgresql-dns-link"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.postgresql.name
  virtual_network_id    = azurerm_virtual_network.main.id

  registration_enabled = false
}
