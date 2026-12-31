# Fry Lab Infrastructure

A documented small-business IT environment built from scratch as a hands-on sysadmin lab.
It simulates **Fry Lab Inc.** (about 25 staff) with Active Directory, a firewall, file services,
hybrid identity, Linux servers, monitoring, backups and disaster recovery.
Everything uses free or evaluation software.

> This is a lab, not employment. Every claim here is backed by a runbook, change record or test log in this repo.

## Architecture
![Phase 1 network](architecture/phase1-network-diagram.svg)

Four zones (Management, Servers, Clients, DMZ) behind one OPNsense firewall. Phase 1 dashboard: `architecture/phase1-opnsense-dashboard.png`.

## Status
| Phase | Topic | Status |
|---|---|---|
| 0 | Foundations | In progress |
| 1 | Virtual datacenter and firewall | Complete (restore tested); monitoring check comes in Phase 6 |
| 2 | Windows core (AD, DNS, DHCP, GPO, file server) | In progress: `dc01`, Active Directory, DNS, DHCP (with relay), staff accounts, Group Policy and file server (`fs01`) built. Backup and restore test still to do |
| 3 | Endpoints and patching | Not started |
| 4 | Hybrid identity (Entra ID) | Not started |
| 5 | Linux and automation | Not started |
| 6 | Monitoring and security | Not started |
| 7 | Backup and disaster recovery | Not started |
| 8 | Operations and portfolio | Not started |

## Skills demonstrated
Only items I built and documented in this repo are listed. Each links to its evidence.

### Phase 1: virtual datacenter and firewall
- **Virtualization (Hyper-V):** virtual switches (Private, Internal, NAT), VM creation and sizing, generation and boot-mode troubleshooting. See `sops/SOP-001-build-opn01-firewall.md`.
- **Network segmentation:** four isolated zones (Management, Servers, Clients, DMZ) with a /24 address plan and a firewall between them. See `standards/naming-and-ip-plan.md` and `architecture/`.
- **Firewall deployment (OPNsense):** installation, interface assignment by MAC address, per-zone gateways, WAN setup behind NAT. See `runbooks/opn01-firewall.md`.
- **Backup and recovery:** configuration backup stored outside the repo, with a tested restore. See the build log for 2026-12-14.
- **Troubleshooting:** kernel panic and boot-loop diagnosis, filesystem repair with `fsck`, installer media errors. See `build-log/` and the failure table in SOP-001.
- **Change management and documentation:** SOPs, runbooks, change records, build logs and an incident report. See `changes/`, `incidents/` and `templates/`.
- **Automation:** PowerShell scripts to start and stop the lab safely. See `scripts/`.
- **Version control:** Git and GitHub workflow with secrets and installer images excluded by `.gitignore`.

_Later phases add to this list as they are completed._

## Repo map
- `standards/` naming, IP plan, policies
- `architecture/` diagrams (SVG or draw.io source, plus PNG screenshots)
- `runbooks/` how to operate each service
- `sops/` repeatable procedures
- `changes/` one file per change
- `incidents/` one file per failure
- `scripts/` PowerShell and Ansible
- `security/` baselines, scan reports
- `dr/` disaster recovery plan, restore test log
- `build-log/` dated notes from every session
- `templates/` copy these when writing new docs

## Rules
1. Never commit passwords, keys, tokens or real home-network addresses.
2. A service is done only when it has a runbook, a backup that has been restored once, and a monitoring check.
3. Write the build log entry the same day.
