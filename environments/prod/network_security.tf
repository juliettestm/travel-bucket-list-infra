resource "azurerm_network_security_group" "postgresql" {
  name                = "nsg-postgresql-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name

  security_rule {
    name                       = "AllowContainerAppsToPostgreSQL"
    priority                   = 100
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5432"
    source_address_prefix      = azurerm_subnet.container_apps.address_prefixes[0]
    destination_address_prefix = azurerm_subnet.postgresql.address_prefixes[0]
  }

  security_rule {
    name                       = "AllowPostgreSQLSubnetInternal"
    priority                   = 110
    direction                  = "Inbound"
    access                     = "Allow"
    protocol                   = "Tcp"
    source_port_range          = "*"
    destination_port_range     = "5432"
    source_address_prefix      = azurerm_subnet.postgresql.address_prefixes[0]
    destination_address_prefix = azurerm_subnet.postgresql.address_prefixes[0]
  }

  security_rule {
    name                       = "DenyOtherVnetInbound"
    priority                   = 4000
    direction                  = "Inbound"
    access                     = "Deny"
    protocol                   = "*"
    source_port_range          = "*"
    destination_port_range     = "*"
    source_address_prefix      = "VirtualNetwork"
    destination_address_prefix = azurerm_subnet.postgresql.address_prefixes[0]
  }

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

resource "azurerm_subnet_network_security_group_association" "postgresql" {
  subnet_id                 = azurerm_subnet.postgresql.id
  network_security_group_id = azurerm_network_security_group.postgresql.id
}
