# Dedicated-Volume GPO Folder Redirection & Cloud Linux Workstation Integration (AWS EC2)

[← Back to Master Infrastructure Portfolio](../README.md) | [View Redirection & SMB Audit Script](../scripts/audit-redirection-and-smb.ps1)

## Executive Summary & Business Problem Solved
* **Business Problem 1 — Local Workstation Data Silos, OS Disk Exhaustion & Folder Enumeration:** Employees routinely save critical documents to local `Documents` folders rather than central file servers, risking data loss when endpoints fail. Simultaneously, storing redirected shares on the `C:\` OS volume risks server crashes from disk exhaustion, while default root share permissions allow users to browse peer directory names.
* **Business Problem 2 — Windows 10 End-of-Support Lifecycle Costs & Remote Attack Surface:** Facing Windows 10 end-of-support (October 2025) and Windows 11 hardware upgrade costs, organizations require a zero-licensing-cost Linux desktop alternative capable of authenticating against Windows Active Directory file shares—without exposing `TCP 3389` (RDP) to brute-force attacks on the public internet.
* **Production Cloud Solution:**
  1. Attached and formatted a dedicated **AWS EBS data volume (`D:`)** on `MyServer`, provisioned a hidden SMB share (**`D:\Shares\UserData`** shared as **`UserData$`**), hardened root NTFS ACLs (`This folder only` for `Authenticated Users` + `CREATOR OWNER` on `Subfolders and files only`), and deployed **`GPO_User_Folder_Redirection`** (`lab.IT125.internal`) with **Exclusive User Ownership** and graceful GPO-removal rollback.
  2. Provisioned a hardened **Ubuntu Server 26.04.1 LTS** cloud workstation (**`MyUbuntu`** / `172.31.35.40`) on **AWS EC2 (`t3.small`)** running **XFCE 4** and **XRDP** (`ssl-cert` TLS-enabled + `ufw` host firewall active), accessed over an encrypted **SSH local port-forwarding tunnel** (`localhost:13389` → `TCP 3389`), and validated cross-platform **SMB (`TCP 445`)** file share authentication and PowerShell compliance auditing against `MyServer` (`172.31.19.117`).

---

## Hybrid Cloud Identity, Dedicated Storage & Zero-Public-RDP Architecture

```mermaid
graph TD
    subgraph AWS_VPC["AWS VPC Private Network (172.31.0.0/16)"]
        DC["<b>Windows Server 2022 DC & File Server (MyServer)</b><br/>Host: EC2AMAZ-KCAOGDN (172.31.19.117 | us-east-1c)<br/>Domain: lab.IT125.internal<br/>Dedicated EBS D: -> D:\Shares\UserData (Hidden Share: UserData$)"]
        WIN["<b>Domain-Joined Windows Client (MyClient)</b><br/>Private Subnet: us-east-1c | GPO: GPO_User_Folder_Redirection<br/>Documents -> \\EC2AMAZ-KCAOGDN\UserData$\%USERNAME%"]
        UBU["<b>Ubuntu 26.04.1 LTS Cloud Desktop (MyUbuntu)</b><br/>Private IP: 172.31.35.40 (us-east-1d) | Compute: t3.small<br/>GUI: XFCE 4 + XRDP (ssl-cert) | Firewall: UFW Active<br/>Ops Dir: ~/infra-ops/runbooks"]

        WIN <==>|"GPO Folder Redirection & SMB (TCP 445)"| DC
        UBU <==>|"Cross-Platform SMB Auth (TCP 445)"| DC
    end

    ADMIN["<b>Administrator Workstation</b><br/>AWS Fleet Manager + Encrypted SSH Tunnel (ssh -L 13389:localhost:3389)"]
    ADMIN -.->|"HTTPS / Fleet Manager"| DC
    ADMIN -.->|"HTTPS / Fleet Manager"| WIN
    ADMIN ==>|"SSH TCP 22 (My IP /32) -> Local RDP 13389"| UBU
```

---

## Production Hardening & Governance Specifications

### 1. Microsoft-Recommended Root NTFS Permissions (`D:\Shares\UserData`)
To prevent employees from enumerating other users' redirected directory names while allowing Windows to auto-provision personal subfolders at logon, inheritance was disabled on `D:\Shares\UserData` with the following explicit ACLs:

| Security Principal | NTFS Permission Level | Scope (`Applies to`) | Engineering Purpose |
| :--- | :--- | :--- | :--- |
| **`SYSTEM`** | **Full Control** | *This folder, subfolders and files* | Required by Windows OS and Folder Redirection Client-Side Extension |
| **`Administrators`** | **Full Control** | *This folder, subfolders and files* | Root administrative management (blocked from user subfolders once exclusive ownership applies) |
| **`CREATOR OWNER`** | **Full Control** | *Subfolders and files only* | Grants each user exclusive ownership and control over their auto-created `%USERNAME%` directory |
| **`Authenticated Users`** | *Create Folders / Append Data*, *List Folder*, *Read Attributes*, *Traverse* | *This folder only* | Permits folder creation at logon without propagating read access into peer directories |

### 2. Group Policy Folder Redirection Lifecycle (`GPO_User_Folder_Redirection`)

| Lifecycle Stage | GPO Setting | Operational & Security Behavior |
| :--- | :--- | :--- |
| **Hidden Target Path** | `Basic – Redirect everyone's folder to the same location` (`\\EC2AMAZ-KCAOGDN\UserData$`) \vert{} Auto-creates `\\EC2AMAZ-KCAOGDN\UserData$\<username>\Documents` on first logon without exposing root share to `net view` |
| **Data Privacy** | `Grant the user exclusive rights to Documents` = **Enabled** | Sets user as sole NTFS **Owner** and strips `Administrators` / `Domain Admins` from subfolder ACLs |
| **Data Migration** | `Move the contents of Documents to the new location` = **Enabled** | Transparently transfers existing local files to dedicated `D:` storage during logon |
| **GPO Rollback** | `Redirect the folder back to the local userprofile location when policy is removed` | Safely restores redirected files to `C:\Users\<username>\Documents` when unlinked |

### 3. Cloud Linux Workstation Hardening & Tunneling (`MyUbuntu`)

| Layer | Production Configuration / Command | Security & Operational Benefit |
| :--- | :--- | :--- |
| **Zero-Public-RDP Tunnel** | `ssh -i key.pem -L 13389:localhost:3389 ubuntu@<Public-IP>` | Eliminates public internet exposure of `TCP 3389`; RDP client connects locally to `localhost:13389` |
| **TLS & Host Firewall** | `sudo adduser xrdp ssl-cert` & `sudo ufw allow 22,3389/tcp && sudo ufw enable` | Grants XRDP access to system TLS keys and enforces defense-in-depth host firewalling |
| **Compute Right-Sizing** | Ubuntu Server 26.04.1 LTS on `t3.small` (`25 GiB` EBS) | Eliminates GUI swap contention (`0%` swap) while maintaining low cloud cost |
| **Config & Process Ops** | `~/infra-ops/runbooks/baseline-config.conf` (`.bak`) & XFCE Task Manager | Standardizes configuration backups and terminates hung processes by **PID** |
| **Cross-OS SMB Auth** | `smb://172.31.19.117/share_files/` (`TCP 445`) via Thunar File Manager | Authenticates Ubuntu workstation sessions against Windows Server 2022 AD shares |

---

## Implementation & Verification Proof

### Phase A: Dedicated-Volume GPO Folder Redirection & ACL Hardening

#### 1. Group Policy Target & Exclusive Ownership Configuration
Provisioned `D:\Shares\UserData` (`\\EC2AMAZ-KCAOGDN\UserData$`) on a dedicated `10 GiB` AWS EBS volume and configured `GPO_User_Folder_Redirection` in `gpmc.msc` with per-user subfolder creation, exclusive user rights, automatic content migration, and local-profile rollback.  <div align="center"> <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-gpo-folder-redirection-config.png" alt="GPO Folder Redirection Target and Settings" width="750"> <p><em>Figure 6.1: Group Policy Folder Redirection configuration targeting hidden share <code>\\EC2AMAZ-KCAOGDN\UserData$</code> with exclusive user ownership and graceful policy-removal rollback enabled.</em></p> </div> <br><br>  #### 2. Client UNC Redirection & Domain Admin Privacy Enforcement Executed `gpupdate /force` with foreground logon refresh on `MyClient`, verifying user documents automatically relocated to `\\EC2AMAZ-KCAOGDN\UserData$\<username>\Documents` while NTFS exclusive ownership blocked unauthorized Domain Admin browsing on `MyServer`.

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-redirection-unc-and-admin-privacy-lock.png" alt="UNC Redirection and Domain Admin Access Denied" width="750">
  <p><em>Figure 6.2: Empirical proof of centralized UNC document redirection on the client alongside exclusive-ownership NTFS isolation blocking unauthorized Domain Admin browsing on <code>D:\Shares\UserData</code>.</em></p>
</div>
<br><br>

#### 3. Hardened Root NTFS ACL Enforcement (`D:\Shares\UserData`)
Disabled NTFS inheritance on the Folder Redirection root directory (`D:\Shares\UserData`) and configured explicit Microsoft-recommended ACL scoping—restricting `Authenticated Users` to **This folder only** while delegating subfolder ownership to `CREATOR OWNER` so employees cannot enumerate peer directories.

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-hardened-redirection-ntfs-acls.png" alt="Advanced Security Settings for UserData Root NTFS Permissions" width="750">
  <p><em>Figure 6.3: Advanced Security Settings for <code>D:\Shares\UserData</code> proving inheritance is disabled and explicit ACLs isolate peer directory enumeration via <code>This folder only</code> and <code>CREATOR OWNER</code> scoping.</em></p>
</div>
<br><br>

#### 4. Graceful GPO Unlinking & Local Profile Reversion
Unlinked `GPO_User_Folder_Redirection` in `gpmc.msc` and forced a foreground policy refresh on both nodes, verifying user `Documents` reverted cleanly back to local workstation storage (`C:\Users\<username>\Documents`).

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-gpo-rollback-local-reversion.png" alt="GPO Rollback Local Reversion" width="750">
  <p><em>Figure 6.4: Automated Group Policy rollback verification confirming user files safely migrated back to local workstation storage upon GPO unlinking.</em></p>
</div>
<br><br>

---

### Phase B: Cloud Linux Workstation Deployment & Cross-Platform SMB

#### 5. AWS EC2 Ubuntu 26.04.1 LTS Provisioning, UFW Hardening & XRDP Activation
Launched `MyUbuntu` (`Ubuntu 26.04.1 LTS`, `t3.small`, `25 GiB` EBS) in AWS EC2, executed the XFCE + XRDP deployment script, added `xrdp` to `ssl-cert`, enabled `ufw`, and verified `ens5` private networking (`172.31.35.40/20`) via EC2 Instance Connect.

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-aws-ec2-ubuntu-instance-and-xrdp.png" alt="AWS EC2 Ubuntu 26.04.1 Instance and Network Verification" width="750">
  <p><em>Figure 6.5: AWS EC2 Management Console displaying <code>MyUbuntu</code> (<code>3/3 checks passed</code>) alongside EC2 Instance Connect verification of Ubuntu 26.04.1 LTS and private VPC interface <code>172.31.35.40</code>.</em></p>
</div>
<br><br>

#### 6. Tunneled XFCE Desktop Operations, Config Backups & PID Process Governance
Connected via encrypted SSH local port forwarding (`localhost:13389` → `TCP 3389`), created versioned configuration backups inside `~/infra-ops/runbooks`, and inspected/terminated a running `mousepad` process by **PID** in XFCE Task Manager.

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-ubuntu-xfce-process-and-terminal.png" alt="Ubuntu XFCE Terminal and Task Manager PID" width="750">
  <p><em>Figure 6.6: Tunneled Ubuntu 26.04.1 XFCE remote desktop session demonstrating operational configuration backups (<code>~/infra-ops/runbooks</code>) and real-time PID process monitoring in Task Manager.</em></p>
</div>
<br><br>

#### 7. Cross-Platform Linux-to-Windows SMB Interoperability
Authenticated from Ubuntu's Thunar File Manager (`smb://172.31.19.117/share_files/`) to `MyServer` over `TCP 445` using Active Directory domain credentials (`LAB\dvance`), validating cross-OS access to departmental Windows Server file shares (`Marketing` and `Sales`).

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-linux-to-windows-smb-interoperability.png" alt="Linux to Windows SMB File Share Access" width="750">
  <p><em>Figure 6.7: Cross-platform SMB (<code>TCP 445</code>) interoperability allowing an Ubuntu 26.04.1 Linux workstation to authenticate against Windows Server 2022 Active Directory file shares.</em></p>
</div>
<br><br>

#### 8. Automated PowerShell Storage, ACL & Cross-Platform SMB Compliance Audit
Executed [`scripts/audit-redirection-and-smb.ps1`](../scripts/audit-redirection-and-smb.ps1) on `MyServer` to programmatically validate the dedicated `D:` EBS volume, hidden `UserData$` share permissions, `GPO_User_Folder_Redirection` metadata, non-propagating root NTFS ACLs (`NoPropagateInherit` / `InheritOnly`), and live Linux-to-Windows SMB sessions (`172.31.35.40`).

<div align="center">
  <img src="../images/06-folder-redirection-and-linux-cloud-desktop/06-powershell-redirection-and-smb-audit.png" alt="PowerShell Storage, ACL and SMB Compliance Audit" width="750">
  <p><em>Figure 6.8: Automated PowerShell compliance audit (<code>audit-redirection-and-smb.ps1</code>) verifying dedicated <code>D:</code> volume health, <code>NoPropagateInherit</code> root NTFS scoping on <code>D:\Shares\UserData</code>, and active Linux SMB session state.</em></p>
</div>
<br><br>

---

## Troubleshooting & Root Cause Analysis

* **Issue 1 — Folder Redirection Not Applying Immediately After `gpupdate /force`:**  
  **Root Cause:** Folder Redirection is a **User Configuration** Client-Side Extension processed exclusively during **interactive user logon** so Windows can safely migrate open user directories without file-lock conflicts.  
  **Resolution:** Confirmed synchronous foreground processing via `gpupdate /force`, entered `Y` to trigger an immediate logoff, and signed back in to complete UNC path migration.

* **Issue 2 — Domain Admin Blocked From Opening User's Redirected `Documents` Directory:**  
  **Root Cause:** Enabling **Grant the user exclusive rights to Documents** instructs Windows to provision the user's subfolder with the user as the sole NTFS **Owner** and **Full Control** ACE, explicitly stripping `Administrators` and `Domain Admins` to preserve data confidentiality.  
  **Resolution:** Verified this behavior as an intended security guardrail; administrators click **Cancel** rather than taking ownership unless formally investigating a security incident.

* **Issue 3 — Eliminating Public Internet Exposure & GUI Lag on `MyUbuntu`:**  
  **Root Cause:** Running XFCE on `1 GiB` RAM (`t3.micro`) caused swap contention, while AWS Fleet Manager does not broker Linux XRDP sessions and opening `TCP 3389` publicly exposes the host to brute-force scans.  
  **Resolution:** Right-sized `MyUbuntu` to **`t3.small`** (`0%` swap), restricted AWS Security Group ingress to SSH (`TCP 22`) from the admin `/32` IP, added `xrdp` to `ssl-cert` with `ufw` active, and tunneled RDP traffic locally over SSH (`ssh -L 13389:localhost:3389`).