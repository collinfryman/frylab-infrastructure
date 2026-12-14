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
