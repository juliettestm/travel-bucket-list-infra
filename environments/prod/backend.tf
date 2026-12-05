# Configuration du backend distant Terraform sur Azure Blob Storage.
# Cette configuration permet de centraliser et de sécuriser le fichier d'état Terraform (tfstate)
# dans un compte de stockage Azure afin de faciliter la collaboration entre les utilisateurs
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-travel-bucket-list-tfstate"
    storage_account_name = "sttravelbucketstate26"
    container_name       = "tfstate"
    key                  = "prod.terraform.tfstate"
    use_azuread_auth     = true
  }
}
