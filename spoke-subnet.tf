resource "azurerm_subnet" "spokesubnet" {
  for_each                                      = { for s in var.subnets : s.name => s }
  name                                          = each.value.name
  provider                                      = azurerm.src
  resource_group_name                           = var.resource_group.name
  virtual_network_name                          = azurerm_virtual_network.spokevnet.name
  address_prefixes                              = [cidrsubnet(local.base_cidr_block, coalesce(each.value.newbits, var.newbits), each.value.number)]
  default_outbound_access_enabled               = var.enable_outbound
  private_link_service_network_policies_enabled = each.value.private_link_service_policies_enabled
  private_endpoint_network_policies             = each.value.private_endpoint_network_policies

  dynamic "service_endpoint" {
    for_each = var.service_endpoints
    content {
      service            = try(service_endpoint.value.service, service_endpoint.value)
      network_identifier = try(service_endpoint.value.network_identifier, null)
    }
  }

  dynamic "delegation" {
    for_each = each.value.delegation != null ? [each.value.delegation] : (
      each.value.delegation_name != null ? [{ name = each.value.delegation_name, actions = each.value.delegation_actions, label = null }] : []
    )
    content {
      name = coalesce(try(delegation.value.label, null), delegation.value.name)
      service_delegation {
        name    = delegation.value.name
        actions = delegation.value.actions
      }
    }
  }

  # lifecycle {
  #   ignore_changes = [delegation, private_endpoint_network_policies]
  # }
}

resource "azurerm_subnet_network_security_group_association" "spokesubnetnsg" {
  provider                  = azurerm.src
  for_each                  = azurerm_subnet.spokesubnet
  subnet_id                 = each.value.id
  network_security_group_id = azurerm_network_security_group.nsg.id
}