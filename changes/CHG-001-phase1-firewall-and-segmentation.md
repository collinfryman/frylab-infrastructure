# Change: Phase 1 firewall and network segmentation

| Field | Value |
|---|---|
| Date | 2026-12-14 |
| Systems affected | Hyper-V host (new switches, one host virtual adapter), new VM opn01 |
| Risk (low / medium / high) | Low. No External switch, no change to the home network, production servers untouched. |

## Reason
Create the segmented network and firewall that every later phase (Active Directory, file services, monitoring) depends on.

## Plan
Follow SOP-001, steps 1 to 9.

## Test before
Host had only the built-in Default Switch. No lab VMs existed.

## Rollback
1. `Stop-VM "opn01"` (graceful), then `Remove-VM "opn01" -Force`.
2. Delete `C:\HyperV\opn01`.
3. `Remove-VMSwitch "Management","Servers","Clients","DMZ" -Force`.
4. The `vEthernet (Management)` adapter disappears with its switch. No home network change is needed.

## Result
Completed 2026-12-14. Firewall online, all five interfaces up, outbound ping to 1.1.1.1 successful, admin PC reaches the web interface. Config backup taken and stored outside the repo.
Deviations from plan: VM rebuilt as Generation 1 after Generation 2 failed to boot reliably; Management switch changed from Private to Internal so the admin PC can reach the firewall. Both recorded in SOP-001.

## Follow-up
Documentation updated: yes. Restore test of the config backup: passed 2026-12-14. Open item: monitoring check, added in Phase 6.
