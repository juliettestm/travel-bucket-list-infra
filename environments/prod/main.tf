# Création du groupe de ressources Azure permettant de regrouper et d'organiser
# l'ensemble des ressources de l'application Travel Bucket List dans la région définie.
resource "azurerm_resource_group" "main" {
  name     = var.resource_group_name
  location = var.location

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}
