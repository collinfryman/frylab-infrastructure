# 2026-12-14: Phase 1 start - virtual switches and opn01 VM

## Goal
Build the network foundation for Fry Lab Inc.: segmented virtual networks and the firewall VM that routes between them.

## Why this matters
Real companies do not run every device on one flat network. They split it into zones (segments) and put a firewall between them, so a compromised workstation cannot reach servers or the firewall's admin page directly. This build reproduces that design using Hyper-V virtual switches and an OPNsense firewall.

## Pre-checks
- ISOs stored outside the repo in `C:\ISOs` (Server 2025 eval, Windows 11 Enterprise eval, OPNsense 26.7 dvd).
- First OPNsense download was the `vga` USB `.img`, which Hyper-V cannot boot as a DVD. Replaced with the `dvd` `.iso`. Lesson: check the image type before downloading.
- Router admin page open as a rollback path. Home network not at risk: only private switches plus Hyper-V's Default Switch (NAT) were used.

## Design
| Switch | Type | Subnet | Real-world equivalent |
|---|---|---|---|
| Management | Private | 10.10.10.0/24 | Locked-down admin network |
| Servers | Private | 10.10.20.0/24 | Server VLAN |
| Clients | Private | 10.10.30.0/24 | User VLAN |
| DMZ | Private | 10.10.40.0/24 | Public-facing zone |
| Default Switch | Internal (built in) | assigned by Hyper-V | Used as WAN (see decision) |

### Decision: WAN via Default Switch, not an External switch
- An External switch binds to the physical NIC. That briefly interrupts the host's network and puts a second DHCP/routing device on the home LAN, which risks disrupting the household.
- Default Switch (NAT) gives the firewall internet access with no exposure to the home LAN.
- Tradeoff: double NAT. Irrelevant for the skills practiced here. Revisit with a real External connection on the Proxmox host in Phase 5.

## What was built
- Four Private switches: Management, Servers, Clients, DMZ.
- VM `opn01`: Generation 2, 2 vCPU, 2 GB static RAM, 20 GB VHDX in `C:\HyperV\opn01`, Secure Boot off (FreeBSD does not boot under the default Secure Boot template).
- Five NICs in fixed order: WAN (Default Switch), Management, Servers, Clients, DMZ.
- OPNsense dvd ISO attached, set as first boot device.

## Issues
- First `New-VM` attempt failed: a pasted line used apostrophes instead of backticks as line continuation. Re-ran with correct continuation; no partial VM was created.
- Documentation note: FreeBSD on Hyper-V names the NICs `hn0`-`hn4`, not `vtnet*`. Map interfaces by MAC address.

## Status at end of session
`opn01` created and powered off. OPNsense not installed yet.

## Next
- Start `opn01`, install OPNsense (UFS), eject the ISO.
- Assign interfaces by MAC address, set IPs per the IP plan.
- Verify WAN connectivity, then document in a runbook and change record.

---

## Update, same day: firewall online

### What changed from the plan above
- The Generation 2 VM entered a reboot loop after the OPNsense boot menu on this host. Troubleshooting (4 GB RAM, ISO checksum, one vCPU) did not isolate the cause. Rebuilt `opn01` as **Generation 1** with 1 vCPU and 4 GB RAM; it installed and booted normally.
- The Management switch was changed from **Private** to **Internal** so the admin PC can reach the firewall. The host got a virtual adapter `vEthernet (Management)` at `10.10.10.2/24` with no default gateway.

### Mistakes and lessons
- Ejected the install ISO while the installer was still running, which broke the live system (`vm_fault: pager read error`). Fix: halt the VM first, eject, then boot.
- Hard power-offs left the disk unclean and dropped the VM to single-user mode. Fix: `fsck -y /` then `exit`. Lesson: shut VMs down gracefully.
- First interface assignment from OPNsense had WAN and LAN reversed. Corrected through console option 1 (WAN = hn0 on the Default Switch).
- Windows 11 Hyper-V takes automatic checkpoints; disabled on `opn01`.

### Result
- All five interfaces up: WAN (DHCP from the Default Switch), LAN/Management 10.10.10.1, Servers 10.10.20.1, Clients 10.10.30.1, DMZ 10.10.40.1.
- Web wizard completed (hostname `opn01.corp.frylab.internal`).
- Ping to 1.1.1.1 from the firewall: 1 sent, 1 received, 0% loss.
- Configuration backup downloaded and stored outside the repo.
- Dashboard screenshot: `architecture/phase1-opnsense-dashboard.png`. Diagram: `architecture/phase1-network-diagram.svg`.

### Documentation produced
- `sops/SOP-001-build-opn01-firewall.md`
- `runbooks/opn01-firewall.md`
- `changes/CHG-001-phase1-firewall-and-segmentation.md`

### Next
- Restore test of the configuration backup (required before Phase 1 counts as done).
- Phase 2: first Windows Server VM (`dc01`) on the Servers segment, then Active Directory, DNS and DHCP.

### Restore test (2026-12-14, afternoon)
Added a marker alias `TEST_RESTORE` in the firewall, then restored the configuration backup taken after the setup wizard (System > Configuration > Backups > Restore, area All). The restore completed and the firewall came back up. Result: **passed**. Backup file kept outside the repo.
Remaining for the Phase 1 completion rule: monitoring check, which is added in Phase 6 when Zabbix is deployed.
