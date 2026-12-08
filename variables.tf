variable "prefix" { 
  description = "Prefix added to the front of the nsg and vnet"
}

variable "resource_group" {
  description = "resource group object resources will be added to"
  type        = object({
    name     = string
    location = string
  })
}

variable "address" {  
  description = "base address for subnets to be added"
}

variable "dns_servers" {
  description = "ips for dns server"
}


variable "subnets" {
  description = "Array of subnets. Each subnet can optionally have delegation. Set private_link_service_policies_enabled to false only on subnets hosting a Private Link Service."
  type        = list(object({
    name                                  = string
    newbits                               = optional(number)
    number                                = number
    delegation_name                       = optional(string)
    delegation_actions                    = optional(list(string))
    delegation_block_name                 = optional(string)
    private_link_service_policies_enabled = optional(bool, true)
    private_endpoint_network_policies     = optional(string)
    service_endpoints                     = optional(list(object({
      service            = string
      network_identifier = optional(string)
    })))
  }))
}

variable "newbits" {
  default = 4
}

variable "service_endpoints" {
  description = "List of service endpoints to associate with the subnet"
  type        = list(object({
    service            = string
    network_identifier = optional(string)
  }))
}

variable "tags" {
  type    = map
  default = {}
}

variable "enable_outbound" {
  type    = bool
  default = true
}

variable "private_endpoint_network_policies" {
  description = "Default value for private_endpoint_network_policies if not set in subnets"
  type        = string
  default     = "Disabled"
  validation {
    condition     = contains(["Enabled", "Disabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], var.private_endpoint_network_policies)
    error_message = "private_endpoint_network_policies must be one of Enabled, Disabled, NetworkSecurityGroupEnabled, RouteTableEnabled"
  }
}