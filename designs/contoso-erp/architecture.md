# Contoso ERP — Architecture

Source of truth for this design: [`../../virtual-machine-project.md`](../../virtual-machine-project.md)
— the Virtual Machine Project file.

## Hierarchy

Microsoft Entra Tenant `contoso-tenant`
→ Subscription `sub-contoso-prod`
→ Resource Group `rg-contoso-erp-prod` (East US)
→ Virtual Network `vnet-contoso-prod` — `10.0.0.0/16`

## Inside the virtual network

- **Application Subnet — `10.0.1.0/24`**
  - Availability Zone 1: **VM-ERP-01** (ERP Application), OS Disk + 1 TB Data Disk
  - Availability Zone 2: **VM-ERP-02** (ERP Application), OS Disk + 1 TB Data Disk
  - High Availability between the two VMs
- **AzureBastionSubnet — `10.0.2.0/24`**
  - Azure Bastion (`bas-contoso-erp`) — Secure Access
- **Network Security Group `nsg-contoso-erp`**
  - Allow ERP Traffic
  - Restrict Management
  - Deny Unwanted Traffic

Users & Access: Administrators (via Azure Bastion), Users (via Internet / VPN).

## Operations

- **Azure Monitor** `mon-contoso-erp` — Insights & Logs
- **Backup** `rsv-contoso-erp` — VM & Data
- **Azure Policy** `policy-contoso-erp` — Governance
- **Microsoft Defender** `defender-contoso-erp` — Threat Protection

## Key Benefits

High Availability with Availability Zones; Secure Access via Azure
Bastion; Scalable & Managed Infrastructure; Centralized Monitoring &
Backup; Cost Optimized with Right-Sizing; Enterprise-Grade Security.

## Files in this folder

- `design.json` — the design exactly as saved from the Azure Design Playground (nodes, connections, banner, benefits).
- `main.tf` — Terraform for the same design.
- `main.bicep` — Bicep for the same design.

## Notes / gaps to confirm before deployment

- VM size is not set in the saved design — the Terraform/Bicep use a
  `vm_size` variable defaulting to `Standard_B2s` as a placeholder.
  Confirm size, region, and Availability Zone support.
- Each VM has its own OS disk and its own 1 TB data disk; the VMs do
  not share a managed disk.
- Two VMs in separate zones improve infrastructure resilience, but
  application-level clustering, data replication, and a traffic
  distribution solution (Load Balancer / Application Gateway) must be
  designed separately for a working highly available ERP service.
- NSG rules in the code are the three rules from the design. Exact
  ports depend on the ERP application — do not copy broad allow-all
  rules into production.
