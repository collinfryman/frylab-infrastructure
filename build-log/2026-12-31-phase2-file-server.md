# 2026-12-31: Phase 2, file server

## Goal
Build `fs01` and give each department a private shared folder.

## What I did
1. Started the lab and confirmed yesterday's DHCP fix: the first event after startup was `1044`, with no `1059`.
2. Created `fs01` with separate Windows and data disks, and installed Windows Server 2025 Server Core.
3. Set the address `10.10.20.20`, the time zone and the name, then joined it to the domain in the Servers OU.
4. Set up the data disk as `E:`.
5. Created six `DL-<Department>-RW` groups, each containing the matching `GG-` group.
6. Created, locked and shared a folder for each department (SOP-007, CHG-005).
7. Tested the shares as a Finance employee instead of an admin.
8. Installed the December 2026 security updates on `fs01`.

## What went wrong
- The first domain join failed with "The user name or password is incorrect". The second try with the same command worked.
- `Set-Disk` failed because the dash before `-IsOffline` was missing.
- A password reset with 8 characters was refused. That was the 14-character policy from 2026-12-30 working.
- Pasting into the VM windows did not work. Connecting from the host with `Enter-PSSession -VMName` solved it.
- The first Sales test looked like a failure, because the Finance user could connect to the share. The lock is only checked when a user opens something. Listing the folder and saving a file were both denied.

## Result
- Finance user: saved `budget.txt` in Finance. Denied in Sales, both opening and saving.
- `fs01` is in the domain, updated, and serving six shares.

## Open items
- Back up `fs01` and `dc01`, and test a restore. `budget.txt` stays in place for that test.
- The Finance test account has "must change password" turned off. Turn it back on after testing.
- Remove the install DVD from `fs01`.
- Clients need a firewall rule to reach `fs01` (Phase 3).

## Documentation produced
- `sops/SOP-007-build-file-server-and-department-shares.md`
- `changes/CHG-005-file-server-and-department-shares.md`
- `runbooks/fs01-file-server.md`

## Next
Session F: backups with a tested restore, which finishes Phase 2.
