# Change: Password, lockout and screen lock policy

| Field | Value |
|---|---|
| Date | 2026-12-30 |
| Systems affected | All accounts in `corp.frylab.internal`; computers in the Workstations OU |
| Risk (low / medium / high) | Low. No staff are using the domain yet, and existing passwords keep working. |

## Reason
The default policy allowed 7-character passwords. Fry Lab Inc. needs a written baseline before the first PC joins the domain.

## Plan
Follow `sops/SOP-006-set-group-policy-baseline.md`.

| Setting | Before | After |
|---|---|---|
| Minimum password length | 7 | 14 |
| Maximum password age | 42 days | 365 days |
| Lockout threshold | Not recorded | 10 attempts |
| Lockout duration and counter reset | Not recorded | 15 minutes |
| Screen lock on workstations | None | 900 seconds, GPO `WS-ScreenLock` |

## Rollback
See the Rollback section of SOP-006.

## Result
Completed 2026-12-30, about 11:20. `Get-ADDefaultDomainPasswordPolicy` shows the new password and lockout values.

## Follow-up
- Test `WS-ScreenLock` with the first Windows client in Phase 3. No computer is in the Workstations OU yet.
- Documentation updated: yes (SOP-006, `dc01` runbook).
