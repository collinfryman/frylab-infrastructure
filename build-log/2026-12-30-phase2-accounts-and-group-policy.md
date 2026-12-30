# 2026-12-30: Phase 2, accounts and Group Policy

## Goal
Give Fry Lab Inc. a directory structure, staff accounts, a separate admin account and baseline security policies.

## What I did
1. Started the lab without the per-window `Bypass` line. The `RemoteSigned` setting from yesterday works.
2. Set `DHCPServer` on `dc01` to delayed start, because event 1059 had appeared after three restarts in a row.
3. Created 13 OUs under `OU=FryLab` (SOP-005).
4. Copied the import script and staff list into `dc01` with `Copy-VMFile`, rehearsed with `-WhatIf`, and created 25 staff accounts and 6 department groups.
5. Added one more HR account by hand in Active Directory Users and Computers.
6. Created a named admin account, `adm-cfryman`, and used it for the rest of the session instead of `Administrator`.
7. Added the UPN suffix `frylab.internal` and moved all 27 accounts to the shorter sign-in name.
8. Set the password, lockout and screen lock policies (SOP-006, CHG-004).

## What went wrong
- Server Manager showed red Local Server and All Servers tiles. The cause appears to be five "automatic" services that start only when needed. They are listed in the `dc01` runbook. All the domain's services were running.
- `Set-ADForest` failed with "A positional parameter cannot be found". The dash before `-UPNSuffixes` was missing.
- Searching for the group "HR" found nothing. The box matches the start of a name, so it must be `GG-HR`.
- The first version of the import script used the long `@corp.frylab.internal` names. It now uses `@frylab.internal`.

## Result
- All 27 accounts use `@frylab.internal`.
- Password policy verified: 14 characters, 24 remembered, 365 days maximum, lockout after 10 attempts for 15 minutes.
- `WS-ScreenLock` is linked to the Workstations OU and set to 900 seconds.

## Open items
- At the next startup, confirm that event 1059 is gone now that DHCP has a delayed start.
- Test the screen lock on a real PC in Phase 3.
- Clients need more firewall rules before a PC can join the domain.

## Documentation produced
- `sops/SOP-005-create-ous-staff-and-admin-accounts.md`
- `sops/SOP-006-set-group-policy-baseline.md`
- `changes/CHG-004-password-lockout-and-screen-lock-policy.md`
- `scripts/New-FryLabStaff.ps1` and `scripts/data/staff.csv`

## Next
Session E: the `fs01` file server, with department shares and permissions.
