variable "subscription_id" {
  description = "ID de l'abonnement Azure"
  type        = string
}

variable "resource_group_name" {
  description = "Nom du Resource Group Azure"
  type        = string
  default     = "rg-travel-bucket-list-prod"
}

variable "location" {
  description = "Region Azure"
  type        = string
  default     = "francecentral"
}


variable "postgresql_admin_login" {
  description = "Identifiant administrateur PostgreSQL"
  type        = string
  default     = "traveladmin"
}

variable "postgresql_admin_password" {
  description = "Mot de passe administrateur PostgreSQL"
  type        = string
  sensitive   = true
}
