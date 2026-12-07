# Azure Design Playground — notes

The Azure Design Playground is the visual drag-and-drop tool used to
design the Contoso ERP architecture in this repo.

It was built as a Muse web artifact (a TypeScript / React app) from the
AI Atlas reference at https://aiatlas.codefirsttech.ai/#/playground/azure

What it does:

- Left palette: 90+ Azure resources in 14 groups, with search and
  spoken "learn about" descriptions.
- Canvas: nested drag-and-drop design — Tenant → Subscription →
  Resource Group → resources; networks hold subnets, subnets hold VMs.
  Connect resources by dragging their handles.
- Right panel: Properties, Outline, and Checks tabs. Checks reports
  errors such as overlapping subnets or a subnet without an NSG, and
  can auto-fix them.
- Top toolbar: undo/redo, zoom, fit, panel, tidy up, labels, spoken
  warnings, templates, export, build guide, full screen.
- Export: JSON, Terraform, Bicep, PNG, or a summary. Build guide:
  step-by-step instructions to build the design in Azure.
- Templates: guided scratch, Secure web app + SQL, Hub-and-spoke, AKS,
  AI chat RAG, plus Web App, Multi-tier VM, and AKS + Container Registry.

Default design on open: **Contoso ERP – Final Project Architecture**
(see `../designs/contoso-erp/` and `../../virtual-machine-project.md`).
Checks on that design: **0 errors — "No problems"**.

The playground app itself runs in Muse and depends on the Muse
runtime, so its source is not included here as a standalone app —
this folder is notes only. The design it produced is in
`../designs/contoso-erp/design.json`.
