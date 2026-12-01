# Workstation Domain Join, AGDLP RBAC & NTFS File Governance (AWS EC2)

[← Back to Master Infrastructure Portfolio](../README.md) | [View PowerShell Audit Script](../scripts/audit-rbac-ntfs-compliance.ps1)

## Executive Summary & Business Problem Solved
* **Business Problem:** Deploying an Active Directory Domain Controller delivers zero operational value until employee workstations are joined to the domain and file servers enforce strict **Least-Privilege** boundaries. Without structured **Role-Based Access Control (RBAC)** and explicit **NTFS Access Control Lists (ACLs)**, any authenticated user on a shared network drive can browse or modify confidential departmental records across Sales, Marketing, and Executive leadership.
* **Enterprise Cloud Solution:** Bound a Windows workstation (`MyClient`) to the AWS-hosted **`lab.IT125.internal`** Active Directory domain, hardened AWS VPC Security Group rules using **Security-Group-to-Security-Group referencing** (`sg-...`), engineered an enterprise **AGDLP** (**A**ccounts → **G**lobal Groups → **D**omain **L**ocal Groups → **P**ermissions) hierarchy, and enforced departmental file isolation on **`C:\Share_Files`** (`\\172.31.19.117\Share_Files`) over SMB (`TCP 445`) by disabling NTFS permission inheritance.

---

## Cloud Domain Join & AGDLP File Governance Architecture

```mermaid
graph TD
    subgraph AWS_VPC["AWS VPC Private Network (172.31.19.0/20)"]
        DC["<b>Domain Controller & File Server: MyServer</b><br/>Host: EC2AMAZ-KCAOGDN (172.31.19.117)<br/>Domain: lab.IT125.internal"]
        CL["<b>Domain-Joined Workstation: MyClient</b><br/>Preferred DNS: 172.31.19.117<br/>Mapped Drive: M: -> \\172.31.19.117\Share_Files<br/>Break-Glass Local Admin: ClientServer"]
        CL <==>|"SG-Scoped: DNS 53, Kerberos 88, LDAP 389, SMB 445, RPC 135"| DC
    end

    subgraph AGDLP["Microsoft AGDLP RBAC Hierarchy"]
        U_MGR["<b>David Vance (dvance)</b><br/>OU: Managers"]
        U_SLS["<b>Sarah Jenkins (sjenkins)</b><br/>OU: Sales Users"]
        U_MKT["<b>Marcus Chen (mchen)</b><br/>OU: Marketing Users"]

        GG_MGR["<b>GG_Manager</b> (Global Security)"]
        GG_SLS["<b>GG_Sales</b> (Global Security)"]
        GG_MKT["<b>GG_Marketing</b> (Global Security)"]

        DL_SLS["<b>DL_Share_Sales_Full</b> (Domain Local)"]
        DL_MKT["<b>DL_Share_Marketing_Full</b> (Domain Local)"]

        U_MGR --> GG_MGR
        U_SLS --> GG_SLS
        U_MKT --> GG_MKT

        GG_SLS --> DL_SLS
        GG_MGR -.->|"Transitive Access"| DL_SLS
        GG_MKT --> DL_MKT
        GG_MGR -.->|"Transitive Access"| DL_MKT
    end

    subgraph NTFS["NTFS File System Isolation (C:\Share_Files)"]
        ROOT["<b>Root SMB Share: \\172.31.19.117\Share_Files</b><br/>Share ACL: Authenticated Users (Full Control)"]
        F_SLS["<b>C:\Share_Files\Sales</b><br/>Inheritance: Disabled | Explicit: DL_Share_Sales_Full"]
        F_MKT["<b>C:\Share_Files\Marketing</b><br/>Inheritance: Disabled | Explicit: DL_Share_Marketing_Full"]
        ROOT --> F_SLS
        ROOT --> F_MKT
    end

    DC --> AGDLP
    DL_SLS ==> F_SLS
    DL_MKT ==> F_MKT
```

---

## Network Security & Access Governance Matrix

### 1. Least-Privilege AWS VPC Security Group Rules (`MyServer`)

| Traffic Category | Protocol & Port(s) | Authorized Source | Security Design Rationale |
| :--- | :--- | :--- | :--- |
| **DNS Resolution** | `TCP 53`, `UDP 53` | `MyClient` SG (`sg-...`) | Resolves `_ldap._tcp` and `_kerberos._tcp` SRV records for `lab.IT125.internal` |
| **Kerberos Auth** | `TCP 88`, `UDP 88` | `MyClient` SG (`sg-...`) | Issues Ticket Granting Tickets (TGT) and service tickets for domain logons |
| **LDAP Directory** | `TCP 389`, `UDP 389` | `MyClient` SG (`sg-...`) | Queries user objects, OU paths, and AGDLP group memberships |
| **SMB File Share** | `TCP 445` | `MyClient` SG (`sg-...`) | Delivers GPOs (`SYSVOL`) and maps network drive `X:` (`\\172.31.64.44\Share_Files`) |
| **RPC & Dynamic** | `TCP 135`, `49152–65535` | `MyClient` SG (`sg-...`) | Supports domain join RPC endpoint mapping and remote directory administration |
| **Internal ICMP** | `Custom ICMP - IPv4 (Echo)` | `MyClient` SG (`sg-...`) | Enables private VPC reachability testing (`ping 172.31.64.44`) |
| **Admin Reachability** | `Custom ICMP` / `TCP 3389` | Admin Public IP (`/32`) | Restricts external diagnostics/RDP strictly to the administrator's public `/32` IP (Fleet Manager tunnels over outbound `TCP 443`) |

### 2. AGDLP Role-Based Access Control (RBAC) Matrix

| Corporate User | Username | Organizational Unit | Global Group (`GG_*`) | Domain Local Group (`DL_*`) | `S:\Sales` Access | `M:\Marketing` Access |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **David Vance** | `dvance` | `Managers` | `GG_Manager` | `DL_Share_Sales_Full`, `DL_Share_Marketing_Full` | **Full Control** *(Transitive)* | **Full Control** *(Transitive)* |
| **Sarah Jenkins** | `sjenkins` | `Sales Users` | `GG_Sales` | `DL_Share_Sales_Full` | **Full Control** | **Access Denied** |
| **Marcus Chen** | `mchen` | `Marketing Users` | `GG_Marketing` | `DL_Share_Marketing_Full` | **Access Denied** | **Full Control** |
| **Local Break-Glass** | `ClientServer` | *Workstation SAM* | *Local `Administrators`* | *Non-Domain Local Account* | *Offline Recovery Only* | *Offline Recovery Only* |

---

## Implementation & Verification Proof

### 1. AWS VPC Security Group Hardening & Domain Join (`lab.IT125.internal`)
Configured inbound AWS VPC Security Group rules on `MyServer` scoped strictly to `MyClient`'s Security Group ID (`sg-...`), pointed `MyClient`'s Preferred DNS Server to `172.31.19.117`, and bound the workstation to `lab.IT125.internal`.

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-aws-ec2-vpc-security-group.png" alt="AWS EC2 Instances and Security Group Rules" width="750">
  <p><em>Figure 5.1: AWS EC2 Management Console and least-privilege VPC Security Group rules permitting Active Directory and SMB traffic strictly between the workstation and Domain Controller.</em></p>
</div>
<br><br>

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-client-dns-and-domain-join.png" alt="Client DNS and Domain Join Confirmation" width="750">
  <p><em>Figure 5.2: Client DNS redirection to the authoritative Domain Controller (<code>172.31.19.117</code>) and successful workstation bind to <code>lab.IT125.internal</code>.</em></p>
</div>
<br><br>

### 2. Multi-Node AWS Systems Manager Fleet Manager GPO Synchronization
Verified in **AWS Systems Manager Fleet Manager** that `MyClient` automatically pulled and applied the domain-wide desktop branding Group Policy upon domain logon.

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-fleet-manager-dual-vm-gpo.png" alt="Fleet Manager Dual VM GPO Sync" width="750">
  <p><em>Figure 5.3: Multi-node AWS Systems Manager Fleet Manager session confirming automatic Group Policy wallpaper synchronization across the newly domain-joined workstation.</em></p>
</div>
<br><br>

### 3. AGDLP Security Architecture & Explicit NTFS Subfolder Isolation
Structured departmental Organizational Units (`Managers`, `Sales Users`, `Marketing Users`) in **Active Directory Users and Computers (`dsa.msc`)** and implemented Microsoft's **AGDLP** model by nesting Global role groups (`GG_Sales`, `GG_Marketing`, `GG_Manager`) inside Domain Local resource groups (`DL_Share_Sales_Full`, `DL_Share_Marketing_Full`). On the file server, configured `C:\Share_Files` with `Authenticated Users: Full Control` at the SMB share level, then disabled NTFS inheritance on `Sales` and `Marketing` subfolders so only `SYSTEM`, `Administrators`, and the owning `DL_Share_*` group have access.

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-aduc-agdlp-rbac-architecture.png" alt="ADUC AGDLP RBAC Architecture" width="750">
  <p><em>Figure 5.4: Active Directory Users and Computers (<code>dsa.msc</code>) implementing Microsoft's AGDLP RBAC model with Global role groups nested inside Domain Local resource groups.</em></p>
</div>
<br><br>

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-smb-share-and-ntfs-acls.png" alt="SMB Share and Explicit NTFS ACLs" width="750">
  <p><em>Figure 5.5: Defense-in-depth file server permissions pairing root SMB sharing (<code>C:\Share_Files</code>) with non-inherited NTFS ACLs assigned to Domain Local (<code>DL_*</code>) security groups.</em></p>
</div>
<br><br>

### 4. End-User Least-Privilege Validation & PowerShell Compliance Audit
Validated mapped network drive `M:` (`\\172.31.19.117\Share_Files`) across user personas—confirming `mchen` is restricted to `Marketing` (denied `Sales`) while `dvance` accesses both folders via transitive `GG_Manager` membership—and verified all OUs, AGDLP groups, and NTFS ACL protection flags programmatically using [`scripts/audit-rbac-ntfs-compliance.ps1`](../scripts/audit-rbac-ntfs-compliance.ps1).

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-ntfs-isolation-user-proof.png" alt="End User NTFS Isolation Proof" width="750">
  <p><em>Figure 5.6: Mapped network drive validation confirming strict departmental NTFS isolation for staff (<code>mchen</code>) and transitive cross-departmental access for management (<code>dvance</code>).</em></p>
</div>
<br><br>

<div align="center">
  <img src="../images/05-domain-join-rbac-ntfs-file-governance/05-powershell-agdlp-ntfs-audit.png" alt="PowerShell AGDLP and NTFS Audit" width="750">
  <p><em>Figure 5.7: Automated PowerShell RBAC and NTFS compliance audit (<code>audit-rbac-ntfs-compliance.ps1</code>) verifying AGDLP group nesting and blocked NTFS inheritance.</em></p>
</div>
<br><br>

---

## Engineering Issues, Troubleshooting & Root Cause Analysis

* **Issue 1 — AWS Security Group Rule Conflict (`You may not specify a referenced group id for an existing IPv4 CIDR rule`):**  
  **Root Cause:** AWS treats IPv4 CIDR rules (`0.0.0.0/0`) and Security Group reference rules (`sg-...`) as distinct rule types; attempting to attach `MyClient`'s Security Group ID onto an existing row containing `0.0.0.0/0` triggers a validation error.  
  **Fix:** Deleted the legacy CIDR rules on Active Directory ports (`53`, `88`, `135`, `389`, `445`, `49152–65535`) and created clean inbound rules referencing `MyClient`'s `sg-...` ID exclusively.

* **Issue 2 — External `nslookup` and Private IP `ping` Behavior from Admin Workstation:**  
  **Root Cause:** Querying `nslookup lab.IT125.internal` without specifying a target DNS server routes the lookup to a public ISP resolver (returning `Non-existent domain`), while private RFC 1918 addresses (`172.31.64.44`) are non-routable over the public internet.  
  **Fix:** Tested private ICMP/DNS reachability internally from `MyClient` inside the AWS VPC (`172.31.64.0/20`) and verified external resolution by targeting `MyServer`'s Public IPv4 address explicitly (`nslookup lab.IT125.internal <Public-IP>`) with temporary `/32` IP scoping.

* **Issue 3 — Domain Join Failure (`An Active Directory Domain Controller could not be contacted`):**  
  **Root Cause:** `MyClient` initially queried the default AWS VPC DNS resolver (`172.31.0.2`), which cannot resolve internal `_ldap._tcp` or `_kerberos._tcp` SRV records for `lab.IT125.internal`.  
  **Fix:** Redirected `MyClient`'s Preferred DNS Server to `172.31.64.44` (`MyServer`) while keeping DHCP enabled for IP assignment.

* **Issue 4 — Standard Domain Users Denied Interactive Fleet Manager / RDP Logon:**  
  **Root Cause:** Windows workstations restrict remote desktop logons by default to local `Administrators` and members of the local **Remote Desktop Users** group.  
  **Fix:** Added `dvance`, `sjenkins`, and `mchen` to `MyClient`'s local **Remote Desktop Users** group via `compmgmt.msc`, while retaining local administrator `ClientServer` for offline break-glass recovery.

* **Issue 5 — Cross-Departmental Folder Exposure via Default NTFS Inheritance:**  
  **Root Cause:** Subfolders created inside `C:\Share_Files` automatically inherited broad read/write ACLs from the parent directory.  
  **Fix:** Disabled inheritance on `C:\Share_Files\Sales` and `C:\Share_Files\Marketing`, converted inherited entries to explicit permissions (preserving `SYSTEM` and `Administrators`), removed inherited user entries, and granted `Full Control` strictly to `DL_Share_Sales_Full` and `DL_Share_Marketing_Full`.