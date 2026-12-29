# Change: DHCP relay and firewall rules on opn01

| Field | Value |
|---|---|
| Date | 2026-12-29 |
| Systems affected | `opn01` (Dnsmasq disabled, DHCP relay added, two firewall rules), `dc01` (DHCP role and Clients scope) |
| Risk (low / medium / high) | Low. Lab zones only. The home network is not touched. |

## Reason
Machines in the Clients zone need automatic addresses. The DHCP server is `dc01` in the Servers zone, and DHCP broadcasts do not cross the firewall. This closes the DHCP follow-up from CHG-002.

## Plan
1. Install, authorize and configure DHCP on `dc01` with a Clients scope of `10.10.30.100` to `.199`.
2. Disable Dnsmasq on `opn01`. It was on by default, bound to Management, and uses the relay's port (UDP 67).
3. Add a relay from Clients to `10.10.20.10`.
4. Add two rules, both Pass, IPv4 UDP, destination port 67:

| Interface | Source | Destination | Position | Description |
|---|---|---|---|---|
| Servers | `10.10.20.10` | This Firewall | Above the RFC1918 block | dc01 may answer the DHCP relay |
| Clients | Clients network | `10.10.20.10` | Only rule on Clients | Clients may renew DHCP leases |

5. Apply and take a configuration backup.

Full procedure: `sops/SOP-004-deploy-dhcp-with-relay.md`.

**Difference from CHG-002:** that record suggested allowing the whole Servers network to reach UDP 67. Only `dc01` runs DHCP, so the rule allows only `10.10.20.10`.

## Test before
No DHCP service existed for Clients, and the Clients interface had no rules.

## Rollback
1. Disable the relay, delete the two rules, re-enable Dnsmasq, apply.
2. Or restore the 2026-12-28 configuration backup under System > Configuration > Backups.

## Result
Completed 2026-12-29, about 17:40. A test VM in Clients received `10.10.30.100/24` with gateway `10.10.30.1`, DNS `10.10.20.10` and DHCP server `10.10.20.10`. `dc01` listed the matching lease. A configuration backup was taken at 17:18 and stored outside the repo.

## Follow-up
- Lease **renewal** through the new Clients rule has not been tested on its own. Check it with the first Windows client in Phase 3.
- Clients can only reach UDP 67 on `dc01`. Domain logins, DNS and internet access need more rules before the first PC joins the domain.
- Documentation updated: yes (both runbooks, IP plan, SOP-004).
