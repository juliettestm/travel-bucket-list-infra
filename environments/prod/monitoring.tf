# Création d'un espace de travail Log Analytics pour centraliser les journaux de l'application et assurer le suivi de son activité.
resource "azurerm_log_analytics_workspace" "app" {
  name                = "law-travel-bucket-list-prod"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
  daily_quota_gb      = 0.5

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création d'une alerte Azure Monitor permettant de détecter les erreurs HTTP 5xx retournées par l'application.
resource "azurerm_monitor_metric_alert" "http_5xx" {
  count = var.container_image == "" ? 0 : 1

  name                = "alert-travel-bucket-list-http-5xx"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_container_app.web[0].id]
  description         = "Déclenchée si l'application reçoit des réponses HTTP 5xx."
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"

  criteria {
    metric_namespace = "Microsoft.App/containerapps"
    metric_name      = "Requests"
    aggregation      = "Total"
    operator         = "GreaterThan"
    threshold        = 0

    dimension {
      name     = "StatusCodeCategory"
      operator = "Include"
      values   = ["5xx"]
    }
  }

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création d'une alerte Azure Monitor permettant de détecter une dégradation des performances lorsque le temps de réponse moyen dépasse 2 secondes.
resource "azurerm_monitor_metric_alert" "response_time" {
  count = var.container_image == "" ? 0 : 1

  name                = "alert-travel-bucket-list-response-time"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_container_app.web[0].id]
  description         = "Déclenchée si le temps de réponse moyen dépasse 2 secondes."
  severity            = 3
  frequency           = "PT1M"
  window_size         = "PT5M"

  criteria {
    metric_namespace = "Microsoft.App/containerapps"
    metric_name      = "ResponseTime"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 2000
  }

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création d'une alerte Azure Monitor permettant de surveiller la consommation mémoire du conteneur et de détecter les dépassements du seuil de 80 %.
resource "azurerm_monitor_metric_alert" "memory_usage" {
  count = var.container_image == "" ? 0 : 1

  name                = "alert-travel-bucket-list-memory"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [azurerm_container_app.web[0].id]
  description         = "Déclenchée si la mémoire moyenne dépasse 80 % de la limite de 1 Gio."
  severity            = 2
  frequency           = "PT1M"
  window_size         = "PT5M"

  criteria {
    metric_namespace = "Microsoft.App/containerapps"
    metric_name      = "WorkingSetBytes"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 858993459
  }

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}

# Création d'un tableau de bord Azure Workbook permettant de visualiser les journaux de l'application, de suivre son activité et de faciliter le diagnostic des incidents.
resource "azurerm_application_insights_workbook" "app" {
  count = var.container_image == "" ? 0 : 1

  name                = "06b9e0ca-5dbb-46c2-9b89-f3a09e6a14a2"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  display_name        = "Travel Bucket List - Supervision"
  description         = "Tableau de bord des journaux de l'application Container Apps."
  category            = "workbook"
  source_id           = lower(azurerm_log_analytics_workspace.app.id)

  data_json = jsonencode({
    version = "Notebook/1.0"
    items = [
      {
        type = 1
        content = {
          json = "# Supervision de Travel Bucket List\n\nLes journaux sont conservés dans Log Analytics pendant 30 jours. Les alertes Azure Monitor portent sur les erreurs HTTP 5xx, le temps de réponse et la mémoire."
        }
        name = "text - 0"
      },
      {
        type = 3
        content = {
          version       = "KqlItem/1.0"
          query         = "ContainerAppConsoleLogs_CL\n| where TimeGenerated > ago(24h)\n| summarize Nombre=count() by bin(TimeGenerated, 1h)\n| render timechart"
          size          = 0
          timeContext   = { durationMs = 86400000 }
          queryType     = 0
          resourceType  = "microsoft.operationalinsights/workspaces"
          visualization = "timechart"
        }
        name = "query - 1"
      },
      {
        type = 3
        content = {
          version       = "KqlItem/1.0"
          query         = "ContainerAppConsoleLogs_CL\n| where TimeGenerated > ago(24h)\n| project TimeGenerated, ContainerAppName_s, RevisionName_s, Log_s\n| order by TimeGenerated desc\n| take 100"
          size          = 0
          timeContext   = { durationMs = 86400000 }
          queryType     = 0
          resourceType  = "microsoft.operationalinsights/workspaces"
          visualization = "table"
        }
        name = "query - 2"
      }
    ]
    isLocked            = false
    fallbackResourceIds = [lower(azurerm_log_analytics_workspace.app.id)]
  })

  tags = {
    project     = "travel-bucket-list"
    environment = "prod"
    managed_by  = "terraform"
  }
}
