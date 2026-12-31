# Change: File server and department shares

| Field | Value |
|---|---|
| Date | 2026-12-31 |
| Systems affected | New server `fs01`; new `DL-` groups in Active Directory |
| Risk (low / medium / high) | Low. New server with no existing users or data. |

## Reason
Fry Lab Inc. staff need shared storage where each department can reach only its own files.

## Plan
Follow `sops/SOP-007-build-file-server-and-department-shares.md`.

| Department | Share | Permission group | Members |
|---|---|---|---|
| Finance | `\\fs01\Finance` | `DL-Finance-RW` | `GG-Finance` |
| HR | `\\fs01\HR` | `DL-HR-RW` | `GG-HR` |
| IT | `\\fs01\IT` | `DL-IT-RW` | `GG-IT` |
| Leadership | `\\fs01\Leadership` | `DL-Leadership-RW` | `GG-Leadership` |
| Operations | `\\fs01\Operations` | `DL-Operations-RW` | `GG-Operations` |
| Sales | `\\fs01\Sales` | `DL-Sales-RW` | `GG-Sales` |

## Rollback
Remove the shares and shut down `fs01`. Nothing else depends on it yet.

## Result
Completed 2026-12-31. Tested as a Finance employee: saving a file in Finance worked, and opening or saving in Sales was denied. The other four shares have the same settings but were not tested as a user.

## Follow-up
- Clients need a firewall rule to reach `fs01` before staff PCs can open the shares (Phase 3).
- Documentation updated: yes (SOP-007, `fs01` runbook, IP plan).
