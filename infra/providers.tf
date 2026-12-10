terraform {
  required_providers {
    azurerm = { source = "hashicorp/azurerm", version = "~> 4.0" }
  }
  backend "azurerm" {
    resource_group_name  = "rg-tfstate-syed"
    storage_account_name = "sttfstatesyed30019"
    container_name       = "tfstate"
    key                  = "day2ops.tfstate"
    use_oidc             = true
    use_azuread_auth     = true
  }
}

provider "azurerm" {
  features {}
  use_oidc = true   # client, tenant, subscription come from ARM_* env vars
}