output "resource_group_name" {
  value = azurerm_resource_group.lab.name
}

output "vnet_name" {
  value = azurerm_virtual_network.vnet.name
}

output "storage_account_name" {
  value = azurerm_storage_account.storage.name
}

output "vm_private_ip" {
  value = azurerm_network_interface.vm_nic.private_ip_address
}
