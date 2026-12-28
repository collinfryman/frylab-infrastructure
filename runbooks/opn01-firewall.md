# Runbook: opn01 firewall

| Field | Value |
|---|---|
| Host | opn01.corp.frylab.internal (Hyper-V VM, Generation 1) |
| Software | OPNsense 26.7 |
| Resources | 1 vCPU, 4 GB RAM (fixed), 20 GB disk at `C:\HyperV\opn01` |
| Web interface | https://10.10.10.1 from the admin PC (`10.10.10.2`) |
| Login | `root`; password is in the password manager |

## Interfaces
In the web interface each interface has a description (Management, Servers, Clients, DMZ). OPNsense still uses the built-in names LAN, OPT1, OPT2 and OPT3 internally, shown in the Name column below.

| Name | Device | Zone | Address |
|---|---|---|---|
| WAN | hn0 | Default Switch (outside) | DHCP, `172.x` |
| LAN | hn1 | Management | 10.10.10.1/24 |
| OPT1 | hn2 | Servers | 10.10.20.1/24 |
| OPT2 | hn3 | Clients | 10.10.30.1/24 |
| OPT3 | hn4 | DMZ | 10.10.40.1/24 |

## Start and stop
- Start the lab: `scripts\start-lab.ps1 -Name opn01` (add other VM names as needed). The firewall always starts first.
- Stop the lab: `scripts\stop-lab.ps1`. The firewall stops last.
- Stop only this VM: `Stop-VM "opn01"`. Never use `-TurnOff` unless it is hung.

## Health check
1. Dashboard: all interfaces up, services green.
2. Interfaces > Diagnostics > Ping `1.1.1.1`: replies.
3. From the admin PC: `Test-NetConnection 10.10.10.1 -Port 443`.

## Firewall rules
Alias `RFC1918_nets` = `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16` (all private ranges).

Servers zone (interface OPT1), in this order. The first matching rule wins:
| # | Action | Protocol | Source | Destination | Purpose |
|---|---|---|---|---|---|
| 1 | Pass | ICMP echo | Servers net | This Firewall | Servers may ping the firewall |
| 2 | Block | any | Servers net | `RFC1918_nets` | Servers cannot reach other zones or the home LAN |
| 3 | Pass | any | Servers net | any | Servers may reach the internet (to be tightened in Phase 6) |

Management has the default allow rule. Clients and DMZ have no rules yet, so they are blocked. See `changes/CHG-002-servers-zone-firewall-rules.md`.

## Backup and restore
- Backup: System > Configuration > Backups > Download configuration. Store outside the repo.
- Restore: System > Configuration > Backups > Restore, choose the XML file. Expect a reload.
- Take a new backup after every change to firewall rules or interfaces.

## Known issues
- Generation 2 VM rebooted in a loop on this host: use Generation 1.
- Do not eject the ISO during install, and do not hard power off: both caused disk errors.

## Related
`sops/SOP-001-build-opn01-firewall.md`, `changes/CHG-001-phase1-firewall-and-segmentation.md`
