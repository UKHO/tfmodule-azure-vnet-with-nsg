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
  description = "Array of subnets. Delegation and private_endpoint_network_policies apply to both new and existing subnets. Set these attributes explicitly to preserve existing configurations and avoid drift. private_endpoint_network_policies defaults to Disabled when omitted. Set private_link_service_policies_enabled to false only on subnets hosting a Private Link Service."
  type = list(object({
    name               = string
    newbits            = optional(number)
    number             = number
    delegation_name    = optional(string)
    delegation_actions = optional(list(string))
    delegation_label   = optional(string)
    delegation = optional(object({
      name    = string
      actions = list(string)
      label   = optional(string)
    }))
    private_link_service_policies_enabled = optional(bool, true)
    private_endpoint_network_policies     = optional(string)
  }))

  validation {
    condition = alltrue([
      for s in var.subnets :
      contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], coalesce(s.private_endpoint_network_policies, "Disabled"))
    ])
    error_message = "private_endpoint_network_policies must be one of: Disabled, Enabled, NetworkSecurityGroupEnabled, RouteTableEnabled."
  }
}

variable "newbits" {
  default = 4
}

variable "service_endpoints" {
  description = "Service endpoints for the subnets. Each entry can be a plain string (\"Microsoft.Storage\") or an object ({ service = \"Microsoft.Storage\", network_identifier = optional })."
  type        = any

  validation {
    condition     = alltrue([for e in var.service_endpoints : can(tostring(e)) || can(e.service)])
    error_message = "Each service endpoint must be a string or an object with a 'service' attribute."
  }
}

variable "tags" {
  type    = map
  default = {}
}

variable "enable_outbound" {
  type    = bool
  default = true
}