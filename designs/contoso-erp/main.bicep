// Contoso ERP — Azure Virtual Machine Infrastructure (Bicep)
//
// Generated from designs/contoso-erp/design.json and
// virtual-machine-project.md. Architecture design / learning project —
// review and validate before deploying to a real subscription.
//
// Deploy with:
//   az deployment group create \
//     --resource-group rg-contoso-erp-prod \
//     --template-file main.bicep \
//     --parameters adminPassword='<secure-password>'
//
// Placeholders to confirm: vmSize (default Standard_B2s), admin
// credentials (use Key Vault / SSH keys in production), and the exact
// ERP application port in the NSG rules.

targetScope = 'resourceGroup'

@description('Azure region for the ERP environment.')
param location string = 'East US'

@description('VM size. Placeholder — confirm size, region and Availability Zone support before deployment.')
param vmSize string = 'Standard_B2s'

@description('Admin username for the VMs.')
param adminUsername string = 'azureadmin'

@secure()
@description('Admin password for the VMs. Do not commit a real password.')
param adminPassword string

// Virtual network — 10.0.0.0/16
resource vnet 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: 'vnet-contoso-prod'
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        // Application subnet — 10.0.1.0/24
        name: 'snet-erp-app'
        properties: {
          addressPrefix: '10.0.1.0/24'
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
      {
        // Azure Bastion requires this exact subnet name.
        name: 'AzureBastionSubnet'
        properties: {
          addressPrefix: '10.0.2.0/24'
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
    ]
  }
}

// Network Security Group — Allow ERP Traffic, Restrict Management, Deny Unwanted Traffic
resource nsg 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-contoso-erp'
  location: location
  properties: {
    securityRules: [
      {
        name: 'Allow-ERP-Traffic'
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '443'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
        }
      }
      {
        name: 'Restrict-Management'
        properties: {
          priority: 110
          direction: 'Inbound'
          access: 'Deny'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRanges: [
            '22'
            '3389'
          ]
          sourceAddressPrefix: 'Internet'
          destinationAddressPrefix: '*'
        }
      }
      {
        name: 'Deny-Unwanted-Traffic'
        properties: {
          priority: 4096
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '*'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource bastionPip 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: 'pip-bas-contoso-erp'
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource bastion 'Microsoft.Network/bastionHosts@2024-05-01' = {
  name: 'bas-contoso-erp'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'bastion-ip'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/AzureBastionSubnet'
          }
          publicIPAddress: {
            id: bastionPip.id
          }
        }
      }
    ]
  }
}

// Virtual machines — one per Availability Zone, each with its own
// OS disk and its own 1 TB data disk.
resource vm01Nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: 'nic-vm-erp-01'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'internal'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/snet-erp-app'
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource vm02Nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: 'nic-vm-erp-02'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'internal'
        properties: {
          subnet: {
            id: '${vnet.id}/subnets/snet-erp-app'
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource vm01 'Microsoft.Compute/virtualMachines@2024-11-01' = {
  name: 'VM-ERP-01'
  location: location
  zones: [
    '1'
  ]
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: 'VM-ERP-01'
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-Datacenter'
        version: 'latest'
      }
      osDisk: {
        caching: 'ReadWrite'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          createOption: 'Empty'
          diskSizeGB: 1024
          caching: 'ReadWrite'
          managedDisk: {
            storageAccountType: 'Premium_LRS'
          }
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: vm01Nic.id
        }
      ]
    }
  }
}

resource vm02 'Microsoft.Compute/virtualMachines@2024-11-01' = {
  name: 'VM-ERP-02'
  location: location
  zones: [
    '2'
  ]
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: 'VM-ERP-02'
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: '2022-Datacenter'
        version: 'latest'
      }
      osDisk: {
        caching: 'ReadWrite'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
      }
      dataDisks: [
        {
          lun: 0
          createOption: 'Empty'
          diskSizeGB: 1024
          caching: 'ReadWrite'
          managedDisk: {
            storageAccountType: 'Premium_LRS'
          }
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: vm02Nic.id
        }
      ]
    }
  }
}

// Operations: Azure Monitor (Log Analytics) and Backup vault
resource monitor 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'mon-contoso-erp'
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
  }
}

resource backupVault 'Microsoft.RecoveryServices/vaults@2024-10-01' = {
  name: 'rsv-contoso-erp'
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {}
}
