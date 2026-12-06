
# Azure Policy - Vérification des tags obligatoires

resource "azurerm_policy_definition" "required_tags" {
  name         = "travel-bucket-list-required-tags"
  policy_type  = "Custom"
  mode         = "Indexed"
  display_name = "Travel Bucket List - Required Tags"
  description  = "Audit des ressources Azure ne possédant pas les tags obligatoires."

  metadata = jsonencode({
    category = "Tags"
  })

  policy_rule = jsonencode({
    if = {
      anyOf = [
        {
          field  = "tags['environment']"
          exists = "false"
        },
        {
          field  = "tags['project']"
          exists = "false"
        },
        {
          field  = "tags['owner']"
          exists = "false"
        },
        {
          field  = "tags['managed_by']"
          exists = "false"
        }
      ]
    }
    then = {
      effect = "audit"
    }
  })
}

# Attribution de la politique au Resource Group

resource "azurerm_resource_group_policy_assignment" "required_tags" {
  name                 = "required-tags-audit"
  resource_group_id    = azurerm_resource_group.main.id
  policy_definition_id = azurerm_policy_definition.required_tags.id
  display_name         = "Travel Bucket List - Audit Required Tags"
  description          = "Contrôle des tags obligatoires sur les ressources du projet."
}
