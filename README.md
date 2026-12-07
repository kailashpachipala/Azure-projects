# Azure Projects

A collection of Azure architecture and learning projects, starting with the
Contoso ERP virtual machine design.

> **Status:** Architecture design / learning project. Nothing in this repo
> has been deployed to a live Azure subscription. Resource names, IP
> ranges, and topology are examples for the Contoso scenario. Review
> current Microsoft Azure documentation and your organisation's
> requirements before deploying anything to production.

## What's in this repo

| Path | What it is |
| --- | --- |
| [`virtual-machine-project.md`](virtual-machine-project.md) | **Virtual Machine Project** — the full Contoso ERP Azure VM project notes: scenario, architecture, resources, network plan, security, availability, backup, implementation sequence, benefits, production-readiness checklist, and what was learned. |
| [`designs/contoso-erp/`](designs/contoso-erp/) | The Contoso ERP design as data and code: `design.json` (the design as saved from the Azure Design Playground), `main.tf` (Terraform), `main.bicep` (Bicep), and `architecture.md` (a short summary). |
| [`azure-design-playground/`](azure-design-playground/) | Notes about the Azure Design Playground app built for this project — the visual drag-and-drop tool used to design the Contoso ERP architecture. |

## Contoso ERP — at a glance

- **Tenant:** Microsoft Entra tenant `contoso-tenant`
- **Subscription:** `sub-contoso-prod`
- **Resource group:** `rg-contoso-erp-prod` (East US)
- **Virtual network:** `vnet-contoso-prod` — `10.0.0.0/16`
- **Application subnet:** `10.0.1.0/24` — VM-ERP-01 in Availability Zone 1 and VM-ERP-02 in Availability Zone 2, each an ERP application instance with an OS disk and a 1 TB data disk
- **Bastion subnet:** `AzureBastionSubnet` — `10.0.2.0/24` — Azure Bastion for secure RDP/SSH access, no public management ports
- **Network Security Group:** `nsg-contoso-erp` — Allow ERP Traffic, Restrict Management, Deny Unwanted Traffic
- **Operations:** Azure Monitor (Insights & Logs), Backup (VM & Data), Azure Policy (Governance), Microsoft Defender (Threat Protection)

Checks on the design in the playground: **0 errors — "No problems"**.

Full details are in [`virtual-machine-project.md`](virtual-machine-project.md).
The diagram in that file is the source of truth for the design; the
Terraform and Bicep in `designs/contoso-erp/` are generated from the same
design and are marked where a value still needs confirming (for example,
VM size — see the production-readiness checklist in the VM project file).

## Future notes

More notes will be added here as they are shared — in particular to
[`virtual-machine-project.md`](virtual-machine-project.md), the Virtual
Machine Project file.

## How to use the Terraform / Bicep

These files are a starting point for building the design in Azure, after
validation. They are not a production deployment on their own.

```bash
# Terraform
cd designs/contoso-erp
terraform init
terraform plan
# terraform apply   # only after reviewing the plan, in your own subscription

# Bicep
cd designs/contoso-erp
az deployment group create \
  --resource-group rg-contoso-erp-prod \
  --template-file main.bicep
```

Before applying either one, confirm the region, VM sizes, quotas,
Availability Zone support, NSG rules for your ERP application, and that
the address ranges do not overlap existing networks.

## References

- [Azure Virtual Machines](https://learn.microsoft.com/azure/virtual-machines/)
- [Azure Virtual Network](https://learn.microsoft.com/azure/virtual-network/)
- [Network Security Groups](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)
- [Azure Bastion](https://learn.microsoft.com/azure/bastion/)
- [Availability Zones](https://learn.microsoft.com/azure/reliability/availability-zones-overview)
- [Azure Monitor](https://learn.microsoft.com/azure/azure-monitor/overview)
- [Azure Backup](https://learn.microsoft.com/azure/backup/backup-overview)
- Original playground reference: https://aiatlas.codefirsttech.ai/#/playground/azure
