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

variable "container_image" {
  description = "Image Docker publiée dans ACR; laisser vide jusqu'à sa publication"
  type        = string
  default     = ""
}

variable "flask_secret_key" {
  description = "Clé secrète Flask, au moins 32 caractères"
  type        = string
  sensitive   = true
  nullable    = false

  validation {
    condition     = length(var.flask_secret_key) >= 32
    error_message = "La clé Flask doit contenir au moins 32 caractères."
  }
}

variable "database_url_secret_version" {
  description = "À incrémenter lorsque le mot de passe PostgreSQL change pour publier une nouvelle version du secret"
  type        = number
  default     = 1

  validation {
    condition = (
      var.database_url_secret_version >= 1 &&
      floor(var.database_url_secret_version) == var.database_url_secret_version
    )
    error_message = "database_url_secret_version doit être un entier positif."
  }
}

variable "flask_secret_key_version" {
  description = "À incrémenter lorsque la clé Flask change pour publier une nouvelle version du secret"
  type        = number
  default     = 1

  validation {
    condition = (
      var.flask_secret_key_version >= 1 &&
      floor(var.flask_secret_key_version) == var.flask_secret_key_version
    )
    error_message = "flask_secret_key_version doit être un entier positif."
  }
}
