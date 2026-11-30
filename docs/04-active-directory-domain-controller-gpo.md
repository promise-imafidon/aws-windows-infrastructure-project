# Module 04: Cloud-Hosted Active Directory Domain Services & Group Policy Governance (AWS EC2)

[← Back to Master Infrastructure Portfolio](../README.md) | [View PowerShell Audit Script](../scripts/audit-ad-dc-health.ps1)

## Executive Summary & Business Impact
* **Business Problem:** Decentralized **Workgroup** environments force IT operations to manage user credentials, administrative privileges, and desktop configurations manually on every individual server and workstation. As an organization scales, this creates identity sprawl, inconsistent security baselines, and high administrative overhead.
* **Real-World Cloud Solution:** Architected and deployed a centralized **Microsoft Active Directory Domain Services (AD DS)** identity platform (`lab.IT125.internal`) hosted on **Amazon Web Services (AWS) EC2** (`Windows Server 2022 Datacenter`). This deployment centralizes authentication, establishes tiered **Domain Admins** governance, enforces **Organizational Unit (OU)** lifecycle safeguards, automates zero-touch desktop branding via **Group Policy Objects (GPOs)** and SMB file shares, and validates directory health via DNS SRV, `gpresult`/`rsop.msc`, and PowerShell automation.

---

## Cloud & Identity Architecture Flow

```mermaid
graph LR
    subgraph AWS["AWS VPC Private Subnet (172.31.64.0/20)"]
        EC2["<b>MyServer (EC2 t3.micro)</b><br/>Host: EC2AMAZ-KCAOGDN<br/>IP: 172.31.64.44 (AWS DHCP)"]
    end

    subgraph CORE["Core Directory Services (lab.IT125.internal)"]
        AD["<b>AD DS & Kerberos</b><br/>Forest Root DC"]
        DNS["<b>Integrated DNS</b><br/>_msdcs.lab.IT125.internal"]
        SMB["<b>SMB Policy Share</b><br/>\\EC2AMAZ-KCAOGDN\Wallpaper"]
    end

    subgraph GOV["Governance & Audit"]
        RBAC["<b>Delegated Admins</b><br/>iNewAdmin / ServerAdmin"]
        GPO["<b>LSDOU Policy Engine</b><br/>Domain Wallpaper GPO"]
        AUDIT["<b>Verification Stack</b><br/>rsop.msc / PowerShell Audit"]
    end

    EC2 --> AD
    AD <--> DNS
    AD --> RBAC
    SMB --> GPO
    AD --> GPO
    GPO --> AUDIT
```

---

## Cloud & Identity Architecture Specifications

| Infrastructure Layer | Configuration / Parameter | Production Engineering Rationale |
| :--- | :--- | :--- |
| **Cloud Compute Platform** | AWS EC2 `t3.micro` (`Windows Server 2022 Datacenter`) | Elastic cloud-hosted Domain Controller orchestrated via AWS Systems Manager Fleet Manager and RDP |
| **AWS VPC Networking** | Private IP `172.31.64.44/20` (`ec2.internal` DNS suffix) | Preserved AWS-managed DHCP lease and EC2 hostname (`EC2AMAZ-KCAOGDN`) to prevent ENI detachment |
| **Active Directory Forest** | `lab.IT125.internal` (`DC=lab,DC=IT125,DC=internal`) | Non-routable `.internal` namespace prevents split-horizon DNS collisions with public internet domains |
| **Privileged Access Model** | Dedicated `iNewAdmin` & `ServerAdmin` → `Domain Admins` | Eliminates shared built-in `Administrator` usage while maintaining individual auditability |
| **Policy & Asset Delivery** | `Domain Wallpaper` GPO + `\\EC2AMAZ-KCAOGDN\Wallpaper` | Enforces standardized corporate desktop branding over `TCP 445` (`Everyone: Read` SMB share) |

---

## Phase 1: AWS Cloud Infrastructure & Pre-Promotion Baseline

### 1. AWS EC2 Compute & VPC Network Verification
Provisioned and validated the `MyServer` Windows Server 2022 instance inside an Amazon VPC private subnet, verifying active security group rules, instance health checks, and persistent private IPv4 addressing.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-aws-ec2-instance-console-overview.png" alt="AWS EC2 Instance Console Overview" width="750">
  <p><em>Figure 4.1: AWS EC2 Management Console displaying the running Windows Server 2022 instance, VPC subnet assignment, and persistent private IPv4 networking.</em></p>
</div>
<br><br>

### 2. Pre-Promotion Network & Workgroup State Audit
Audited the operating system network stack via `ipconfig` (`172.31.64.44`, `ec2.internal`) and confirmed standalone `WORKGROUP` status in **Server Manager → Local Server** prior to installing directory roles.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-local-sever-manager.png" alt="Server Manager Pre-Promotion Baseline on AWS EC2" width="750">
  <p><em>Figure 4.2: Pre-promotion Server Manager baseline confirming Amazon EC2 t3.micro compute, standalone WORKGROUP status, and AWS-managed DHCP networking on Ethernet 3 (<code>EC2AMAZ-FM3SSP7</code>).</em></p>
</div>
<br><br>

---

## Phase 2: Active Directory Forest Promotion & Delegated Governance

### 1. Domain Controller Promotion (`lab.IT125.internal`)
Installed the **Active Directory Domain Services (AD DS)** and integrated **DNS Server** roles, promoted `MyServer` to a new forest root (`lab.IT125.internal`), and verified post-reboot domain membership while keeping the AWS hostname (`EC2AMAZ-KCAOGDN`) intact.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-adds-domain-controller-promotion.png" alt="Server Manager Domain Promotion Verification" width="750">
  <p><em>Figure 4.3: Post-promotion Server Manager console verifying active AD DS and DNS roles under the <code>lab.IT125.internal</code> forest root.</em></p>
</div>
<br><br>

### 2. Delegated Domain Admins & OU Lifecycle Governance
Re-authenticated post-promotion using the built-in domain `Administrator` account, provisioned a dedicated administrative identity (`iNewAdmin`) inside **Active Directory Users and Computers (`dsa.msc`)** with **Domain Admins** privileges, and validated **Organizational Unit (OU)** creation and accidental-deletion protection workflows.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-aduc-delegated-admin-ou-governance.png" alt="ADUC Delegated Admin and OU Structure" width="750">
  <p><em>Figure 4.4: Active Directory Users and Computers confirming tiered Domain Admins delegation (<code>iNewAdmin</code>) and Organizational Unit lifecycle governance.</em></p>
</div>
<br><br>

---

## Phase 3: Centralized Group Policy (`LSDOU`) & AWS Fleet Manager Enforcement

### 1. SMB Network Share & `Domain Wallpaper` GPO Configuration
Created a centralized `C:\Wallpaper` repository with `Everyone: Read` SMB share permissions (`\\EC2AMAZ-KCAOGDN\Wallpaper`) and linked a custom **Group Policy Object (`Domain Wallpaper`)** at the `lab.IT125.internal` domain root under **User Configuration → Administrative Templates → Desktop → Desktop → Desktop Wallpaper**.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-gpmc-smb-wallpaper-policy-config.png" alt="GPMC and SMB Share Policy Configuration" width="750">
  <p><em>Figure 4.5: Group Policy Management Editor and read-only SMB share permissions configured for centralized desktop policy enforcement.</em></p>
</div>
<br><br>

### 2. Live Cloud Desktop Validation in AWS Systems Manager Fleet Manager
Validated policy application by signing out and re-authenticating inside the **AWS Systems Manager Fleet Manager** browser RDP console, confirming automatic wallpaper enforcement upon domain logon.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-aws-fleet-manager-live-gpo-desktop.png" alt="AWS Fleet Manager Live GPO Enforcement" width="750">
  <p><em>Figure 4.6: Browser-based AWS Systems Manager Fleet Manager session verifying live Group Policy desktop enforcement on the cloud Domain Controller.</em></p>
</div>
<br><br>

---

## Phase 4: Multi-Layer Verification (DNS SRV, RSoP & PowerShell Audit)

### 1. Integrated DNS SRV Record Registration Audit
Verified that Active Directory integrated DNS zones (`_msdcs.lab.IT125.internal`) properly registered Kerberos (`_kerberos`) and LDAP (`_ldap`) service locator records using **DNS Manager (`dnsmgmt.msc`)** and CLI `nslookup`.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-dns-srv-records-and-dcdiag-health.png" alt="DNS SRV Records and nslookup Verification" width="750">
  <p><em>Figure 4.7: Integrated DNS Manager SRV records and CLI <code>nslookup</code> output confirming healthy Kerberos and LDAP service discovery for <code>lab.IT125.internal</code>.</em></p>
</div>
<br><br>

### 2. Resultant Set of Policy (`gpresult` & `rsop.msc`) Precedence Audit
Executed `gpresult /r /scope:user` alongside **Resultant Set of Policy (`rsop.msc`)** to verify programmatically and visually that the `Domain Wallpaper` GPO was evaluated and applied under **LSDOU** precedence without filtering or replication errors.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-gpresult-rsop-policy-verification.png" alt="gpresult and rsop.msc Group Policy Audit" width="750">
  <p><em>Figure 4.8: Dual CLI (<code>gpresult</code>) and GUI (<code>rsop.msc</code>) Resultant Set of Policy audit confirming <code>Domain Wallpaper</code> precedence under LSDOU processing.</em></p>
</div>
<br><br>

### 3. Automated PowerShell Directory Health Audit (`audit-ad-dc-health.ps1`)
Executed a custom, read-only PowerShell audit script ([`scripts/audit-ad-dc-health.ps1`](../scripts/audit-ad-dc-health.ps1)) to validate forest metadata, DNS SRV resolution, `Domain Admins` membership, SMB share availability, and GPO deployment status in a single repeatable run.

<div align="center">
  <img src="../images/04-active-directory-domain-controller-gpo/04-powershell-ad-dc-health-audit.png" alt="PowerShell AD DC Health Audit Output" width="750">
  <p><em>Figure 4.9: Automated PowerShell directory health audit (<code>audit-ad-dc-health.ps1</code>) validating forest configuration, DNS SRV resolution, RBAC membership, and GPO state.</em></p>
</div>
<br><br>

---

## Troubleshooting & Root Cause Analysis

* **Symptom:** RDP authentication fails immediately after Domain Controller promotion when signing in with the previously active `ServerAdmin` account.  
  **Root Cause:** Promoting a member server to a Domain Controller migrates local SAM accounts into Active Directory and grants **Domain Admins** membership *exclusively* to the built-in `Administrator` account; standard domain users are denied interactive/RDP logon rights on a Domain Controller by default security policy.  
  **Resolution:** Authenticated via RDP using the built-in domain `Administrator` credentials, opened **Active Directory Users and Computers (`dsa.msc`)**, and added `ServerAdmin` and `iNewAdmin` to the **Domain Admins** group.

* **Symptom:** Deleting a newly created Organizational Unit (`OU`) in ADUC fails with an access/protection error even when logged in as a Domain Admin.  
  **Root Cause:** Active Directory enables **Protect container from accidental deletion** by default on all new OUs to prevent administrators from accidentally deleting nested user accounts, computers, and linked GPOs.  
  **Resolution:** Enabled **View → Advanced Features** in ADUC, opened **Properties → Object**, unchecked **Protect container from accidental deletion**, and removed the staging OU.

* **Symptom:** High risk of complete network detachment if applying traditional on-premises Domain Controller pre-checks (renaming the host and hardcoding a static OS IP) to an AWS EC2 instance.  
  **Root Cause:** AWS EC2 manages instance hostnames and private IPv4 leases externally via the VPC Elastic Network Interface (ENI) metadata service; overriding them inside Windows breaks network connectivity.  
  **Resolution:** Preserved the AWS-assigned hostname (`EC2AMAZ-KCAOGDN`) and persistent private IP (`172.31.64.44`) throughout forest promotion.