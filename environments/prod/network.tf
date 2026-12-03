
# ============================================================
# FRANCE CENTRAL - Réseau de l'application
# ============================================================

resource "azurerm_virtual_network" "main" {
  name                = "vnet-travel-bucket-list-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.0.0.0/16"]

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

resource "azurerm_subnet" "postgresql" {
  name                 = "snet-postgresql-prod"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.1.0/24"]

  service_endpoints = ["Microsoft.Storage"]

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

resource "azurerm_subnet" "container_apps" {
  name                 = "snet-container-apps-prod"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.2.0/23"]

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

# ============================================================
# NORTH EUROPE - Réseau privé PostgreSQL
# ============================================================

resource "azurerm_virtual_network" "northeurope" {
  name                = "vnet-travel-bucket-list-db-ne"
  location            = "northeurope"
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.1.0.0/16"]

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

resource "azurerm_subnet" "postgresql_northeurope" {
  name                 = "snet-postgresql-ne"
  resource_group_name  = azurerm_resource_group.main.name
  virtual_network_name = azurerm_virtual_network.northeurope.name
  address_prefixes     = ["10.1.1.0/24"]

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

# ============================================================
# DNS privé PostgreSQL
# ============================================================

resource "azurerm_private_dns_zone" "postgresql" {
  name                = "travel-bucket-list.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.main.name
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgresql" {
  name                  = "postgresql-dns-link"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.postgresql.name
  virtual_network_id    = azurerm_virtual_network.main.id
  registration_enabled  = false
}

resource "azurerm_private_dns_zone_virtual_network_link" "postgresql_northeurope" {
  name                  = "postgresql-dns-link-ne"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.postgresql.name
  virtual_network_id    = azurerm_virtual_network.northeurope.id
  registration_enabled  = false
}

# ============================================================
# VNET PEERING - France Central <-> North Europe
# ============================================================

resource "azurerm_virtual_network_peering" "france_to_northeurope" {
  name                      = "peer-france-to-northeurope"
  resource_group_name       = azurerm_resource_group.main.name
  virtual_network_name      = azurerm_virtual_network.main.name
  remote_virtual_network_id = azurerm_virtual_network.northeurope.id

  allow_virtual_network_access = true
}

resource "azurerm_virtual_network_peering" "northeurope_to_france" {
  name                      = "peer-northeurope-to-france"
  resource_group_name       = azurerm_resource_group.main.name
  virtual_network_name      = azurerm_virtual_network.northeurope.name
  remote_virtual_network_id = azurerm_virtual_network.main.id

  allow_virtual_network_access = true
}
