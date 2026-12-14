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
| 2 | Windows core (AD, DNS, DHCP, GPO, file server) | Not started |
| 3 | Endpoints and patching | Not started |
| 4 | Hybrid identity (Entra ID) | Not started |
| 5 | Linux and automation | Not started |
| 6 | Monitoring and security | Not started |
| 7 | Backup and disaster recovery | Not started |
| 8 | Operations and portfolio | Not started |

## Skills demonstrated
_Fill in as each phase completes. Only list what you built._

## Repo map
- `standards/` naming, IP plan, policies
- `architecture/` diagrams (draw.io source plus PNG)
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
