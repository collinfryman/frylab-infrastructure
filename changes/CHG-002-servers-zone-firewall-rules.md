# Change: Servers zone firewall rules on opn01

| Field | Value |
|---|---|
| Date | 2026-12-28 |
| Systems affected | `opn01` (new alias, three rules on the Servers interface, OPT1) |
| Risk (low / medium / high) | Low. Only the lab firewall changes. The home network is not touched and the live servers are untouched. |

## Reason
OPNsense blocks every zone that has no rules. `dc01` (Servers zone) needs the internet for DNS forwarding and time sync, but a compromised server must not be able to reach other zones or the home network.

## Plan
1. Firewall > Aliases > add `RFC1918_nets`: type Network(s), content `10.0.0.0/8`, `172.16.0.0/12`, `192.168.0.0/16`, description "Private address ranges". Save and Apply.
2. Firewall > Rules > select the Servers interface (internal name OPT1, description "Servers") and add three rules in this order (direction `in`, other fields default):

| # | Action | Protocol | Source | Destination | Description |
|---|---|---|---|---|---|
| 1 | Pass | ICMP (echo request) | Servers net | This Firewall | Servers may ping the firewall |
| 2 | Block | any | Servers net | `RFC1918_nets` | Servers cannot reach other zones or the home LAN |
| 3 | Pass | any | Servers net | any | Servers may reach the internet |

3. Apply changes.
4. System > Configuration > Backups > Download configuration. Store the file outside the repo.

Rule order matters: the first matching rule wins, so the block in rule 2 must sit above the broad allow in rule 3.

## Test before
`dc01` could not reach the firewall or the internet (no rules on the Servers interface).

## Rollback
1. Firewall > Rules > Servers: delete the three rules. Firewall > Aliases: delete `RFC1918_nets`. Apply changes.
2. Or restore the Phase 1 configuration backup (2026-12-14, taken before this change) under System > Configuration > Backups.

## Result
Completed 2026-12-28, about 09:40. Tests from `dc01`:
- Ping to `10.10.20.1`: succeeded.
- TCP 443 to `1.1.1.1`: succeeded.
- TCP 443 to `10.10.20.1`: failed, as intended.
Configuration backup taken after the change and stored outside the repo.

## Follow-up
- **Known gap:** rule 3 allows every protocol to every public address. Tighten to the ports servers need (DNS, NTP, HTTPS for updates) in Phase 6.
- **Done 2026-12-29 in CHG-003 (limited to `dc01`).** Needed in the DHCP session: the DHCP relay replies from `dc01` go to a firewall address, which rule 2 would block. Add a pass rule for UDP 67 from Servers net to This Firewall above rule 2.
- Documentation updated: yes (`runbooks/opn01-firewall.md`).
