# Terraform Module: for Azure vnet with nsg

## Required Resources

- `Resource Group` exists or is created external to the module.
- `Provider` must be created external to the module.

## Usage

```terraform
variable "address" {
  default = "10.0.1.0/24"
}

variable "subnets" {
  default = []
}

variable "service_endpoints" =
[
  {
    service = "Microsoft.Storage"
  },
  {
    service = "Microsoft.KeyVault"
  }
]

variable "tags" {
  type = map
  default = {
    ENVIRONMENT = "Dev"
  }
}

variable "enable_outbound" {
  type = bool
  default = true
}

variable "subscriptionId {
  default="12312312312-312-312-3-12"
}

provider "azurerm" {
  version = "=2.20.0"
  features {}
  alias = "alias"
  subscription_id = var.SubscriptionId
}

resource "azurerm_resource_group" "gg" {
  name = "existing-rg"
  location = "UKSouth"
  tags = var.tags
}

module "spokesetup" {
  depends_on = [azurerm_resource_group.rg]
  source = "github.com/ukho/tfmodule-azure-vnet-with-nsg?ref=0.12.1"
  providers = {
    azurerm.src = azurerm.spoke
  }
  resource_group = azurerm_resource_group.rg
  prefix = local.ProjectIdentity
  address = local.MAIN_ADDRESS
  dns_servers = local.DNS_SERVERS
  subnets = local.SUBNETS
  newbits = local.NEWBITS
  service_endpoints = local.MAIN_ENDPOINTS
}
```

if you arent worried about the version you use, latest can be retrieved by removing `?ref=x.y.z` from source path

## Example for subnets

subnets are created using an array expecting a `name` and a `number`, number should increment from 0. An optional `newbits` can be set per subnet. If it is not set, the global `newbits` value is used, which defaults to 4. Service endpoints are not set per subnet; they apply to every subnet the module creates (see Service Endpoints).

It is also worth noting, the addition of newbits to the base address should not exceed /29. Azure has the habit of absorbing 5 ip addresses per subnet. so the smallest you could go it a range of 8 ips (/29). with a newbits of 4, this would imply a minimum base of /25 is needed.

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
},
{
  name = "subnet2-subnet"
  number = 1
  newbits = 1 #optional
},
{
  name = "subnet3-subnet"
  number = 4
  newbits = 1 #optional
}]
```

## Subnet delegation

Delegation is set on each subnet entry inside `subnets`. There are two ways to write it.

**Short form** using `delegation_name` and `delegation_actions`. An optional `delegation_label` can also be set:

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
  delegation_name = "Microsoft.Web/serverFarms"
  delegation_actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
  delegation_label = "webapp-delegation" #optional
}]
```

**Full form** using the `delegation` object. This is the form to use when you need a `label`:

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
  delegation = {
    name = "Microsoft.Web/serverFarms"
    actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
    label = "webapp-delegation"
  }
}]
```

The `label` is the name the delegation block gets on the subnet. If you leave it out, the service name (for example `Microsoft.Web/serverFarms`) is used. Set a label when the name already in Azure is different, so Terraform doesn't keep planning a change to it.

Delegation can be mixed with normal subnets in the same `subnets` list:

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
},
{
  name = "subnet2-subnet"
  number = 1
  delegation_name = "Microsoft.Web/serverFarms"
  delegation_actions = ["Microsoft.Network/virtualNetworks/subnets/action"]
}]
```

N.B. Delegation applies to both new and existing subnets. For existing subnets, provide the current delegation configuration to avoid Terraform drift

## Example for subnets hosting a Private Link Service

Azure requires `privateLinkServiceNetworkPolicies` to be `Disabled` on any subnet hosting a Private Link Service. Set the optional `private_link_service_policies_enabled` to `false` on that subnet only. If omitted it defaults to `true` (existing behaviour).

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
},
{
  name = "pls-subnet"
  number = 1
  private_link_service_policies_enabled = false
}]
```

## Private Endpoint Network Policies

Set the optional `private_endpoint_network_policies` on a subnet to control private endpoint network policies. If omitted, it defaults to `Disabled`.

```terraform
subnets = [{
  name = "subnet1-subnet"
  number = 0
},
{
  name = "private-endpoint-subnet"
  number = 1
  private_endpoint_network_policies = "Enabled"
}]
```

Supported values:
- `Disabled` (default)
- `Enabled`
- `NetworkSecurityGroupEnabled`
- `RouteTableEnabled`

N.B. This setting applies to both new and existing subnets. For existing subnets, explicitly provide the current Azure value to preserve the configuration and avoid drift.

## Service Endpoints

Service endpoints are set once for the whole module with the `service_endpoints` variable. Every subnet the module creates gets the same list. You can't set them per subnet.

You can pass a plain list of service names:

```terraform
service_endpoints = ["Microsoft.Storage", "Microsoft.KeyVault"]
```

or objects, if you want to set a `network_identifier`:

```terraform
service_endpoints = [
  {
    service = "Microsoft.Storage"
  },
  {
    service = "Microsoft.KeyVault"
    network_identifier = "/subscriptions/<sub-id>/resourceGroups/<rg>/providers/Microsoft.Network/virtualNetworks/<vnet>/subnets/<subnet>"
  }
]
```

`network_identifier` is optional. It takes the ARM resource ID of a network resource to link the service endpoint to. In most cases you can leave it out and it will default to `null`.

If you keep the list in your `locals`, it looks like this:

```terraform
locals {
  MAIN_ENDPOINTS = [
    {
      service = "Microsoft.Storage"
    },
    {
      service = "Microsoft.KeyVault"
    }
  ]
}
```

Then pass it to the module with `service_endpoints = local.MAIN_ENDPOINTS`.