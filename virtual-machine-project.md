# Contoso ERP -- Azure Virtual Machine Infrastructure

![Azure](https://img.shields.io/badge/Cloud-Microsoft%20Azure-0078D4?logo=microsoftazure&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-High%20Availability-success)
![Project](https://img.shields.io/badge/Project-Learning%20%7C%20Hands--on-blue)

A hands-on Azure infrastructure design project that models how an
enterprise could host its ERP application on Azure Virtual Machines with
secure networking, availability across zones, controlled administrative
access, monitoring, and backup.

> **Project status:** Architecture design / learning project. This
> README documents the proposed design; it does not claim that the
> resources have been deployed to a live Azure subscription.

------------------------------------------------------------------------

## 1. Project scenario

Contoso is a fictional retail company operating approximately 120
stores. It wants to move its existing ERP application infrastructure
from an on-premises environment to Microsoft Azure.

The project uses an **Infrastructure as a Service (IaaS)** approach with
Azure Virtual Machines. The design aims to provide:

-   Reliable ERP application hosting.
-   Separation of network resources and workloads.
-   Secure administrative access without exposing VM management ports to
    the public internet.
-   Better resilience by placing two VMs in separate Availability Zones.
-   Centralized monitoring, backup, governance, and threat protection.

## 2. Architecture overview

The diagram below shows the planned resource hierarchy and the main
relationships between the components.

``` mermaid
flowchart TB
    T["Microsoft Entra tenant<br/>contoso-tenant"]
    S["Azure subscription<br/>sub-contoso-prod"]
    RG["Resource group<br/>rg-contoso-erp-prod"]
    T --> S --> RG

    RG --> VNET["Virtual network<br/>vnet-contoso-prod<br/>10.0.0.0/16"]

    subgraph NETWORK["Azure virtual network"]
      direction LR
      subgraph APP["Application subnet · 10.0.1.0/24"]
        direction TB
        subgraph Z1["Availability Zone 1"]
          VM1["VM-ERP-01<br/>ERP application<br/>OS disk + data disk"]
        end
        subgraph Z2["Availability Zone 2"]
          VM2["VM-ERP-02<br/>ERP application<br/>OS disk + data disk"]
        end
        VM1 <-->|"Application availability / replication design"| VM2
      end
      BAS["AzureBastionSubnet<br/>10.0.2.0/24<br/>Azure Bastion"]
      NSG["Network Security Group<br/>nsg-contoso-erp"]
    end

    VNET --> APP
    VNET --> BAS
    VNET --> NSG
    ADM["Administrators"] -->|"Private management access"| BAS
    BAS -->|"RDP / SSH to private VM IPs"| VM1
    BAS -->|"RDP / SSH to private VM IPs"| VM2

    VM1 --> MON["Azure Monitor<br/>Metrics, logs and alerts"]
    VM2 --> MON
    VM1 --> BK["Azure Backup"]
    VM2 --> BK
    RG --> POL["Azure Policy<br/>Governance"]
    RG --> DEF["Microsoft Defender for Cloud<br/>Security posture and threat protection"]
```

**Important architecture notes**

-   The tenant, subscription, and resource group represent the Azure
    management hierarchy. An Azure subscription is associated with a
    Microsoft Entra tenant; the tenant is not a resource deployed inside
    the subscription.
-   `AzureBastionSubnet` is the required subnet name for Azure Bastion.
    In a real deployment, verify the subnet size and Bastion SKU
    requirements against current Azure guidance.
-   Each VM has its own OS disk and its own data disk in this design.
    The two VMs do **not** automatically share one managed disk.
-   Two VMs in separate Availability Zones improve infrastructure
    resilience, but application-level clustering, data replication, and
    a traffic distribution solution must also be designed and configured
    for a working highly available ERP service.
-   A production user-facing design would normally evaluate an Azure
    Load Balancer or Application Gateway, depending on the ERP
    application's protocol and requirements. It is not included as a
    configured component in this initial diagram.

## 3. Azure resources in the design

  -----------------------------------------------------------------------
  Resource                Proposed name           Purpose
  ----------------------- ----------------------- -----------------------
  Microsoft Entra tenant  `contoso-tenant`        Identity boundary for
                                                  users, groups, and
                                                  application identities

  Subscription            `sub-contoso-prod`      Billing, quotas, and
                                                  resource deployment
                                                  boundary

  Resource group          `rg-contoso-erp-prod`   Logical container for
                                                  the ERP environment

  Virtual network         `vnet-contoso-prod`     Private network for the
                                                  ERP workload

  Application subnet      `snet-erp-app`          Hosts the ERP virtual
                                                  machines

  Bastion subnet          `AzureBastionSubnet`    Dedicated subnet for
                                                  Azure Bastion

  Network Security Group  `nsg-contoso-erp`       Filters inbound and
                                                  outbound network
                                                  traffic

  Virtual machine 1       `VM-ERP-01`             ERP application
                                                  instance in
                                                  Availability Zone 1

  Virtual machine 2       `VM-ERP-02`             ERP application
                                                  instance in
                                                  Availability Zone 2

  Azure Bastion           `bas-contoso-prod`      Secure browser-based
                                                  RDP/SSH access to
                                                  private VMs

  Managed disks           Per-VM OS and data      Persistent
                          disks                   operating-system and
                                                  ERP data storage

  Azure Monitor           `mon-contoso-erp`       Metrics, logs, alerts,
                                                  and operational
                                                  visibility

  Azure Backup            Recovery configuration  Backup and restore for
                                                  supported VM workloads

  Azure Policy            Policy assignments      Enforces organizational
                                                  standards

  Microsoft Defender for  Security configuration  Security posture
  Cloud                                           management and workload
                                                  protection
  -----------------------------------------------------------------------

Names are proposed examples. Confirm naming conventions, supported SKUs,
and resource availability before deployment.

## 4. Network address plan

The following private IPv4 ranges are used for the example design.

  -----------------------------------------------------------------------
  Network                 CIDR                    Intended use
  ----------------------- ----------------------- -----------------------
  `vnet-contoso-prod`     `10.0.0.0/16`           Overall virtual network
                                                  address space

  `snet-erp-app`          `10.0.1.0/24`           ERP virtual machines

  `AzureBastionSubnet`    `10.0.2.0/24`           Azure Bastion
  -----------------------------------------------------------------------

The ranges are illustrative and must be checked for overlap with
existing on-premises networks, peered VNets, and VPN-connected networks.

## 5. Security design

Security is applied in layers:

1.  **Network Security Group:** Allow only required application traffic.
    Restrict management access to the intended administrative path. Deny
    unnecessary inbound traffic.
2.  **Azure Bastion:** Administrators connect to VMs through Bastion
    using their private IP addresses. Do not expose VM RDP (TCP 3389) or
    SSH (TCP 22) directly to the public internet.
3.  **Identity and access:** Use Microsoft Entra ID and role-based
    access control (RBAC) to give people only the permissions they need.
4.  **Disk protection:** Review encryption settings and access controls
    for managed disks.
5.  **Secrets:** Use Azure Key Vault for secrets, certificates, and keys
    when the application requires them.
6.  **Security monitoring:** Use Microsoft Defender for Cloud and Azure
    Monitor to identify and investigate security and operational issues.

The exact NSG rules depend on the ERP application, operating system, and
approved administration model. Do not copy broad allow-all rules into a
production environment.

## 6. Availability, backup, and operations

### Availability

-   Place `VM-ERP-01` and `VM-ERP-02` in different Availability Zones in
    a supported Azure region.
-   Confirm that the selected VM size and region support Availability
    Zones.
-   Configure the ERP application and its data tier for the required
    replication or clustering behavior.
-   Add a Load Balancer or Application Gateway if the application needs
    a supported shared entry point and health-based traffic
    distribution.

### Backup and recovery

-   Configure Azure Backup for supported virtual machine workloads.
-   Define retention, recovery point objectives (RPO), and recovery time
    objectives (RTO).
-   Test restore procedures; a configured backup policy alone does not
    prove that recovery will work.

### Monitoring

Use Azure Monitor to collect relevant platform metrics and logs.
Configure alerts for meaningful conditions such as VM availability, CPU
or memory pressure (where the required agent/metrics are available),
disk capacity, and application health.

## 7. Suggested implementation sequence

The project can be built in the following order in the Azure Design
Playground or, after validation, in a real Azure environment.

1.  Create the conceptual tenant, subscription, and resource group
    hierarchy.
2.  Add the virtual network and define its address space.
3.  Create the application subnet and `AzureBastionSubnet`.
4.  Add the Network Security Group and plan least-privilege rules.
5.  Add the two virtual machines and place them in separate Availability
    Zones.
6.  Add separate OS and data disks for each VM.
7.  Add Azure Bastion and model the private administrative access path.
8.  Add monitoring, backup, policy, and Defender components.
9.  Review traffic flows, identity permissions, resilience, and recovery
    requirements.
10. Document any production gaps before considering deployment.

## 8. Expected benefits

-   **Improved resilience:** Compute resources are distributed across
    Availability Zones.
-   **Controlled administration:** Bastion provides a private management
    path to VMs.
-   **Network segmentation:** Subnets and NSGs help control
    communication.
-   **Operational visibility:** Azure Monitor supports metrics, logs,
    and alerts.
-   **Recoverability:** Azure Backup supports planned recovery
    workflows.
-   **Governance and security:** Azure Policy and Defender for Cloud
    help improve compliance and security posture.

## 9. Production-readiness checklist

-   [ ] Confirm region, VM sizes, quotas, and Availability Zone support.
-   [ ] Check VNet address ranges for overlap with existing networks.
-   [ ] Define application ports and least-privilege NSG rules.
-   [ ] Confirm no public RDP/SSH exposure is required.
-   [ ] Define identity, RBAC, and privileged-access controls.
-   [ ] Design application and database high availability separately
    from VM placement.
-   [ ] Decide whether a Load Balancer or Application Gateway is
    required.
-   [ ] Configure and test backup and restore.
-   [ ] Configure monitoring, diagnostic settings, and actionable
    alerts.
-   [ ] Estimate costs for compute, disks, Bastion, networking,
    monitoring, and backup.
-   [ ] Validate security, disaster recovery, and operational
    procedures.

## 10. What I learned

This project is intended to provide hands-on practice with:

-   Azure resource hierarchy: tenant, subscription, and resource group.
-   Azure Virtual Networks and subnet planning.
-   Network Security Groups and traffic control.
-   Azure Virtual Machines, managed disks, and Availability Zones.
-   Azure Bastion and secure administrative access.
-   Azure Monitor, Azure Backup, Azure Policy, and Defender for Cloud.
-   The difference between a visual architecture design and a
    production-ready deployment.

## 11. References

-   [Azure Virtual
    Machines](https://learn.microsoft.com/azure/virtual-machines/)
-   [Azure Virtual
    Network](https://learn.microsoft.com/azure/virtual-network/)
-   [Network Security
    Groups](https://learn.microsoft.com/azure/virtual-network/network-security-groups-overview)
-   [Azure Bastion](https://learn.microsoft.com/azure/bastion/)
-   [Availability
    Zones](https://learn.microsoft.com/azure/reliability/availability-zones-overview)
-   [Azure
    Monitor](https://learn.microsoft.com/azure/azure-monitor/overview)
-   [Azure
    Backup](https://learn.microsoft.com/azure/backup/backup-overview)

------------------------------------------------------------------------

## Author's note

This is a learning and architecture-design project. Resource names, IP
ranges, and topology are examples for the Contoso scenario. Review
current Microsoft Azure documentation and your organization's
requirements before deploying anything to production.
