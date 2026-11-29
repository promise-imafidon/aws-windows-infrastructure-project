# Enterprise IPv4 Subnetting, VLSM Architecture & Layer 2 Isolation

[← Back to Master Infrastructure Overview](../README.md) | [Download Reproducible Lab (.pkt)](../packet-tracer-files/enterprise-vlsm-segmentation.pkt)

## Business Problem & Architectural Solution
* **Business Challenge:** Operating an entire organization inside a single flat `/24` broadcast domain (`254` hosts) creates unnecessary broadcast traffic overhead, exposes executive and infrastructure endpoints to lateral movement, and wastes IP address blocks when provisioning small point-to-point router links—all while leadership requires zero new physical switch hardware purchases.
* **Engineering Solution:** Architected a **fourth-octet IPv4 segmentation plan** and **Variable Length Subnet Masking (VLSM)** allocation across `192.168.4.0/24` and `192.168.110.0/24`. By borrowing host bits on existing Cisco Catalyst `2960-24TT` Layer 2 switches and sorting allocations from largest to smallest host demand, departments are isolated into deterministic broadcast domains with zero IP fragmentation or hardware capital expenditure.

---

## Architecture & VLSM Allocation Design

### 1. Enterprise Departmental VLSM Plan (`192.168.110.0/24`)
Allocations are ordered strictly from **largest host requirement to smallest** to prevent binary boundary overlap and eliminate wasted address blocks:

| Priority | Department / Link | Required Hosts | Allocated Size | CIDR | Subnet Mask | Network ID | Broadcast Address |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **1** | **Operations** | `90` | `128` | `/25` | `255.255.255.128` | `172.16.40.0` | `172.16.40.127` |
| **2** | **Engineering** | `40` | `64` | `/26` | `255.255.255.192` | `172.16.40.128` | `172.16.40.191` |
| **3** | **Finance** | `20` | `32` | `/27` | `255.255.255.224` | `172.16.40.192` | `172.16.40.223` |
| **4** | **Human Resources** | `10` | `16` | `/28` | `255.255.255.240` | `172.16.40.224` | `172.16.40.239` |
| **5** | **IT Admin** | `5` | `8` | `/29` | `255.255.255.248` | `172.16.40.240` | `172.16.40.247` |
| **6** | **Main Router Link** | `2` | `4` | `/30` | `255.255.255.252` | `172.16.40.248` | `172.16.40.251` |
| **7** | **Backup Router Link** | `2` | `4` | `/30` | `255.255.255.252` | `172.16.40.252` | `172.16.40.255` |

### 2. Fixed-Length Subnet Boundary Reference (`192.168.4.0/24`)

| Subnet Tier | CIDR / Mask | Block Size | Target Network ID | Broadcast Address | Usable Hosts | Assignable Host Range |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Flat Baseline** | `/24` (`255.255.255.0`) | `256` | `192.168.4.0` | `192.168.4.255` | `254` | `192.168.4.1` – `192.168.4.254` |
| **`/25` Subnet 1** | `/25` (`255.255.255.128`) | `128` | `192.168.4.0` | `192.168.4.127` | `126` | `192.168.4.1` – `192.168.4.126` |
| **`/25` Subnet 2** | `/25` (`255.255.255.128`) | `128` | `192.168.4.128` | `192.168.4.255` | `126` | `192.168.4.129` – `192.168.4.254` |
| **`/26` Subnets (1–4)** | `/26` (`255.255.255.192`) | `64` | `.0`, `.64`, `.128`, `.192` | `.63`, `.127`, `.191`, `.255` | `62` each | `+1` to `-1` per subnet block |
| **`/27` Subnet 5** | `/27` (`255.255.255.224`) | `32` | `192.168.4.128` | `192.168.4.159` | `30` | `192.168.4.129` – `192.168.4.158` |

---

## Visual Proof & CLI Validation

### 1. Baseline Flat `/24` Broadcast Domain (Realtime CLI)
Deployed `PC0` (`192.168.4.25/24`) and `PC1` (`192.168.4.68/24`) on a Cisco `2960-24TT` Layer 2 switch. Both hosts resolve within the same `192.168.4.0/24` broadcast domain with `0%` packet loss.

<div align="center">
  <img src="../images/03-ipv4-subnetting-vlsm-segmentation/01-scenario-1-flat-24-realtime.png" alt="Scenario 1 Flat 24 Network Realtime Ping" width="750">
  <p><em>Figure 3.1: Annotated topology and Realtime CLI ping confirming unsegmented Layer 2 reachability across 192.168.4.0/24.</em></p>
</div>
<br><br>

### 2. `/26` Subnet Segmentation & Switch MAC Table Verification
Applying a `/26` mask (`255.255.255.192`) divides the fourth octet into 64-address blocks at `.0`, `.64`, `.128`, and `.192`. `PC0` (`192.168.4.25/26`) and `PC1` (`192.168.4.68/26`) are immediately isolated into separate subnets without a Layer 3 gateway.

<div align="center">
  <img src="../images/03-ipv4-subnetting-vlsm-segmentation/02-scenario-2-isolated-26-subnets.png" alt="Scenario 2 Isolated 26 Subnets" width="750">
  <p><em>Figure 3.2: ICMP timeout proving Layer 2 isolation when endpoints sit on opposite sides of the .64 binary boundary.</em></p>
</div>
<br><br>

Aligning `PC0` into Subnet 2 (`192.168.4.69/26`) restores intra-subnet communication, validated alongside the `2960-24TT` switch's dynamic MAC address table (`show mac address-table`).

<div align="center">
  <img src="../images/03-ipv4-subnetting-vlsm-segmentation/03-scenario-2-fixed-subnet-cli.png" alt="Scenario 2 Fixed Subnet CLI and MAC Table" width="750">
  <p><em>Figure 3.3: Restored ICMP reachability within 192.168.4.64/26 paired with Cisco IOS dynamic MAC table verification.</em></p>
</div>
<br><br>

### 3. `/28` High-Density Subnet Boundary Validation (`255.255.255.240`)
Validated four endpoints configured on a `/28` mask (block size `16`):
* **`PC0` (`.17/28`) ↔ `PC1` (`.30/28`):** Communication **succeeds** inside `192.168.4.16 – 192.168.4.31`.
* **`PC2` (`.78/28`) ↔ `PC3` (`.81/28`):** Communication **fails** because `PC2` is the final host of `192.168.4.64 – 192.168.4.79` while `PC3` is the first host of `192.168.4.80 – 192.168.4.95`.

<div align="center">
  <img src="../images/03-ipv4-subnetting-vlsm-segmentation/04-scenario-3-28-boundary-test.png" alt="Scenario 3 28 Boundary Test" width="750">
  <p><em>Figure 3.4: Realtime CLI verification confirming intra-subnet forwarding (PC0 to PC1) and strict isolation across the .80 boundary (PC2 to PC3).</em></p>
</div>
<br><br>

### 4. Simulation Mode — OSI Model & PDU Header Inspection
Filtered Simulation Mode events strictly to `ARP` and `ICMP` (isolating end-host traffic from background `STP` switch frames) to verify Layer 2 Ethernet frame forwarding and Layer 3 IPv4 packet encapsulation.

<div align="center">
  <img src="../images/03-ipv4-subnetting-vlsm-segmentation/05-simulation-pdu-osi-inspection.png" alt="Simulation Mode PDU and OSI Inspection" width="750">
  <p><em>Figure 3.5: Filtered Simulation Mode PDU inspection validating Layer 2/Layer 3 header encapsulation and clean ICMP delivery.</em></p>
</div>
<br><br>

---

## Troubleshooting & Root Cause Analysis

* **Symptom:** End hosts (`PC0` and `PC1`) display red `X` icons on background frames in Packet Tracer Simulation Mode despite Realtime `ping` succeeding.  
  **Root Cause:** Cisco `2960-24TT` switches broadcast **Spanning Tree Protocol (`STP`)** frames every 2 seconds for loop prevention; end-user PCs drop these frames because workstations do not participate in STP.  
  **Resolution:** Configured Simulation Mode **Event List Filters** to display only `ARP` and `ICMP` protocols during packet inspection.

* **Symptom:** Endpoints wired to the same Layer 2 switch fail to ping after tightening the subnet mask from `/24` to `/26`.  
  **Root Cause:** The `/26` mask (`255.255.255.192`) splits the fourth octet at `.64`, placing `.25` (`192.168.4.0/26`) and `.68` (`192.168.4.64/26`) into separate broadcast domains without a Layer 3 default gateway.  
  **Resolution:** Reassigned `PC0` to an available host address inside Subnet 2 (`192.168.4.69/26`) to restore intra-subnet Layer 2 forwarding.

* **Symptom:** Allocating `/30` router links at the start of `172.16.40.0/24` causes address overlap with larger departmental subnets.  
  **Root Cause:** Large CIDR blocks (`Operations`, `90` hosts, `/25`) must align on strict multiples of `128` (`.0` or `.128`); placing small `/30` blocks at `.0` fragments the lower half of the network.  
  **Resolution:** Sorted all seven VLSM requirements strictly from largest host count (`Operations`, `/25`) to smallest (`Backup Router Link`, `/30`).

---

## Reproducible Artifacts
* **Cisco Packet Tracer Topology:** [`packet-tracer-files/enterprise-vlsm-segmentation.pkt`](../packet-tracer-files/enterprise-vlsm-segmentation.pkt) — Includes all annotated `/24`, `/26`, and `/28` switch topologies ready for CLI and Simulation Mode verification.



