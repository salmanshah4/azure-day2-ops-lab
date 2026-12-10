output "win_public_ip" {
  value = azurerm_public_ip.win.ip_address
}

output "linux_public_ip" {
  value = azurerm_public_ip.lnx.ip_address
}