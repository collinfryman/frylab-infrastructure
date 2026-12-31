# Naming and IP plan

Lab ranges are separate from the home network on purpose. Do not put home addresses in this repo.

## Segments
| Segment | Subnet | Gateway (OPNsense) | Purpose |
|---|---|---|---|
| Management | 10.10.10.0/24 | 10.10.10.1 | Ansible, monitoring, SIEM, ticketing |
| Servers | 10.10.20.0/24 | 10.10.20.1 | Domain controllers, file server, CA |
| Clients | 10.10.30.0/24 | 10.10.30.1 | Windows 11 test workstations |
| DMZ | 10.10.40.0/24 | 10.10.40.1 | Exposed-service tests |

## Address blocks (every /24)
- .1 gateway
- .2-.19 network and infrastructure
- .20-.99 servers and static devices
- .100-.199 DHCP pool (clients segment only)
- Use reservations, not hand-typed static addresses, except for servers and the firewall. DHCP does not serve the Servers segment.
- Exception: the admin PC's Management adapter (`vEthernet (Management)`) uses static `10.10.10.2/24` with no gateway, because DHCP serves the Clients segment only.

## Allocated addresses
| Host | Segment | Address | Notes |
|---|---|---|---|
| opn01 | all zones | `.1` in every zone | Firewall and gateway |
| Admin PC (`vEthernet (Management)`) | Management | 10.10.10.2/24 | Static, no gateway |
| dc01 | Servers | 10.10.20.10/24 | Static (domain controller exception), DNS server for the domain, DHCP server for Clients |
| fs01 | Servers | 10.10.20.20/24 | Static, file server |
| DHCP scope `Clients` | Clients | 10.10.30.100 to .199 | Served by `dc01` through the relay on `opn01` |

## Hostnames
Pattern: `<role><two-digit number>`, lowercase, no spaces.
| Prefix | Role | Example |
|---|---|---|
| opn | Firewall | opn01 |
| dc | Domain controller | dc01, dc02 |
| fs | File server | fs01 |
| ca | Certificate authority | ca01 |
| mon | Monitoring | mon01 |
| sec | SIEM (Wazuh) | sec01 |
| ans | Ansible control node | ans01 |
| tix | Ticketing (GLPI) | tix01 |
| web | Web server | web01 |
| cl | Windows client | cl01, cl02 |

## Domain
- Active Directory: `corp.frylab.internal`, NetBIOS `FRYLAB`
- `.internal` is reserved for private use, so it will never collide with a public domain.

## Accounts
- Usernames are first initial plus last name, lowercase: `jsmith`. Sign-in name (UPN): `jsmith@frylab.internal`, using an added UPN suffix so staff do not type the full domain name.
- Department groups are `GG-<Department>`: GG means global group, which holds people. Domain local groups that hold permissions are `DL-<Resource>-RW` (read and write), and contain `GG-` groups.
- Admin accounts are separate from daily accounts: `adm-<name>` for admin tasks.
- No shared accounts. Service accounts are named `svc-<service>`.
- Secrets live outside this repo.
