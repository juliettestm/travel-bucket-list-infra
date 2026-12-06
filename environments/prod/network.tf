
# ============================================================
# FRANCE CENTRAL - Réseau de l'application
# ============================================================

# Création du réseau virtuel Azure (VNet) dans la région France Central afin d'isoler et de sécuriser les communications entre les différents services de l'application.
resource "azurerm_virtual_network" "main" {
  name                = "vnet-travel-bucket-list-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  address_space       = ["10.0.0.0/16"]

  tags = merge(local.common_tags, {
    owner      = "Titouan"
    managed_by = "terraform"
  })
}

# Création d'un sous-réseau dédié à PostgreSQL avec délégation au service Azure Database for PostgreSQL et activation du point de terminaison de service Microsoft Storage.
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

# Création d'un sous-réseau dédié à Azure Container Apps avec délégation nécessaire à l'hébergement de l'environnement de conteneurs.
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
# DNS privé PostgreSQL
# ============================================================

# Création d'une zone DNS privée permettant de résoudre le nom de domaine du serveur PostgreSQL au sein du réseau virtuel Azure.
resource "azurerm_private_dns_zone" "postgresql" {
  name                = "travel-bucket-list.postgres.database.azure.com"
  resource_group_name = azurerm_resource_group.main.name
  tags = merge(local.common_tags, {
    managed_by = "terraform"
  })
}

# Association de la zone DNS privée au réseau virtuel afin de permettre aux ressources connectées de résoudre le serveur PostgreSQL via son adresse privée.
resource "azurerm_private_dns_zone_virtual_network_link" "postgresql" {
  name                  = "postgresql-dns-link"
  resource_group_name   = azurerm_resource_group.main.name
  private_dns_zone_name = azurerm_private_dns_zone.postgresql.name
  virtual_network_id    = azurerm_virtual_network.main.id
  registration_enabled  = false
  tags = merge(local.common_tags, {
    managed_by = "terraform"
  })
}

