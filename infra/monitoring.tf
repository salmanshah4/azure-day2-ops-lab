resource "azurerm_log_analytics_workspace" "law" {
  name                = "law-day2ops-syed"
  location            = local.location
  resource_group_name = local.rg
  sku                 = "PerGB2018"
  retention_in_days   = 30
  tags                = local.tags
}

# ---------- Monitoring agents ----------
resource "azurerm_virtual_machine_extension" "ama_win" {
  name                       = "AzureMonitorWindowsAgent"
  virtual_machine_id         = azurerm_windows_virtual_machine.app01.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorWindowsAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  tags                       = local.tags
}

resource "azurerm_virtual_machine_extension" "ama_lnx" {
  name                       = "AzureMonitorLinuxAgent"
  virtual_machine_id         = azurerm_linux_virtual_machine.web01.id
  publisher                  = "Microsoft.Azure.Monitor"
  type                       = "AzureMonitorLinuxAgent"
  type_handler_version       = "1.0"
  auto_upgrade_minor_version = true
  tags                       = local.tags
}

# ---------- Windows: disk, CPU, memory + error events ----------
resource "azurerm_monitor_data_collection_rule" "windows" {
  name                = "dcr-day2ops-windows"
  location            = local.location
  resource_group_name = local.rg
  tags                = local.tags

  destinations {
    log_analytics {
      name                  = "law"
      workspace_resource_id = azurerm_log_analytics_workspace.law.id
    }
  }

  data_flow {
    streams      = ["Microsoft-Perf", "Microsoft-Event"]
    destinations = ["law"]
  }

  data_sources {
    performance_counter {
      name                          = "win-perf"
      streams                       = ["Microsoft-Perf"]
      sampling_frequency_in_seconds = 60
      counter_specifiers = [
        "\\LogicalDisk(C:)\\% Free Space",
        "\\Processor(_Total)\\% Processor Time",
        "\\Memory\\Available MBytes"
      ]
    }

    windows_event_log {
      name           = "win-events"
      streams        = ["Microsoft-Event"]
      x_path_queries = ["System!*[System[(Level=1 or Level=2 or Level=3)]]"]
    }
  }
}

# ---------- Linux: auth + system logs ----------
resource "azurerm_monitor_data_collection_rule" "linux" {
  name                = "dcr-day2ops-linux"
  location            = local.location
  resource_group_name = local.rg
  tags                = local.tags

  destinations {
    log_analytics {
      name                  = "law"
      workspace_resource_id = azurerm_log_analytics_workspace.law.id
    }
  }

  data_flow {
    streams      = ["Microsoft-Syslog"]
    destinations = ["law"]
  }

  data_sources {
    syslog {
      name           = "lnx-syslog"
      streams        = ["Microsoft-Syslog"]
      facility_names = ["auth", "authpriv", "syslog"]
      log_levels     = ["Warning", "Error", "Critical", "Alert", "Emergency"]
    }
  }
}

# ---------- Link each VM to its rule ----------
resource "azurerm_monitor_data_collection_rule_association" "win" {
  name                    = "dcra-win-app01"
  target_resource_id      = azurerm_windows_virtual_machine.app01.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.windows.id
  depends_on              = [azurerm_virtual_machine_extension.ama_win]
}

resource "azurerm_monitor_data_collection_rule_association" "lnx" {
  name                    = "dcra-lnx-web01"
  target_resource_id      = azurerm_linux_virtual_machine.web01.id
  data_collection_rule_id = azurerm_monitor_data_collection_rule.linux.id
  depends_on              = [azurerm_virtual_machine_extension.ama_lnx]
}