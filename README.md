# Enterprise Cloud & Network Infrastructure Portfolio

End-to-end systems and network engineering portfolio built on **Amazon Web Services (AWS) EC2** and **Cisco Packet Tracer**. Demonstrates production-aligned cloud server provisioning, browser-based fleet orchestration, Windows security hardening, peer-to-peer SMB access control, and IPv4 VLSM network segmentation.

---

## Infrastructure Architecture Modules

| Phase | Enterprise Solution | Core Technologies | Engineering SOP | Status |
| :--- | :--- | :--- | :--- | :--- |
| **Module 01** | **Cloud Windows Server Provisioning & Fleet Orchestration** | AWS EC2 (`t3.micro`), RDP (`TCP 3389`), Systems Manager Fleet Manager, ICMP | [View Architecture & SOP](docs/01-windows-server-deployment.md) | Completed |
| **Module 02** | **Endpoint Security Hardening & Workgroup SMB Access Control** | Local Security Policy (`secpol.msc`), User GPOs (`mmc.exe`), SMB (`TCP 445`), ACLs | [View Architecture & SOP](docs/02-users-security-domain-join.md) | Completed |
| **Module 03** | **Enterprise IPv4 Subnetting, VLSM Design & Layer 2 Isolation** | IPv4 CIDR, VLSM, Cisco `2960-24TT`, IOS CLI, OSI PDU Analysis | [View Architecture & SOP](docs/03-ipv4-subnetting-vlsm-segmentation.md) | Completed |
| **Module 04** | **Cloud-Hosted Active Directory & Group Policy Governance** | AWS EC2, AD DS (`lab.IT125.internal`), DNS SRV, ADUC, GPMC, `rsop.msc`, PowerShell | [View Architecture & SOP](docs/04-active-directory-domain-controller-gpo.md) | Completed |
| **Module 05** | **Workstation Domain Join, AGDLP RBAC & NTFS File Governance** | AWS VPC SG Referencing, Domain Join, AGDLP Groups, NTFS ACLs, PowerShell | [View Architecture & SOP](docs/05-domain-join-rbac-ntfs-file-governance.md) | Completed |
| **Module 06** | **Dedicated-Volume GPO Folder Redirection & Cloud Linux Workstation** | AWS EBS `D:`, Hidden SMB (`UserData$`), Hardened NTFS ACLs, Ubuntu 26.04.1, XFCE, SSH-Tunneled XRDP, UFW | [View Architecture & SOP](docs/06-folder-redirection-and-linux-cloud-desktop.md) | Completed |

---

## Reproducible Lab Artifacts & Standards
* **Packet Tracer Topologies:** Live `.pkt` network simulations are stored in [`packet-tracer-files/`](packet-tracer-files/) for independent verification.
* **Automation & Audit Scripts:** Read-only PowerShell validation scripts are stored in [`scripts/`](scripts/).
* **Cloud & Network Stack:** AWS (EC2, VPC Security Groups, IAM, Systems Manager), Windows Server 2022 (AD DS, DNS, GPO), Cisco IOS Switching (`2960-24TT`).
* **Documentation Standard:** Every module is structured as an engineering runbook featuring architecture diagrams, standardized `750px` visual/CLI proof, and root-cause troubleshooting logs.