# Runbook: fs01 file server

| Field | Value |
|---|---|
| Host(s) | fs01.corp.frylab.internal (Hyper-V VM, Generation 2) |
| Segment / IP | Servers, `10.10.20.20/24`, gateway `10.10.20.1` (static) |
| Owner | Collin |
| Last reviewed | 2026-12-31 |

## Purpose
Stores Fry Lab Inc.'s department files. Each department can open only its own share.

## Dependencies
- `dc01` for sign-in, group membership and DNS. Without it, nobody can open a share.
- `opn01` for internet access (updates). Not needed for traffic between `fs01` and `dc01`.

## Configuration
| Item | Value |
|---|---|
| OS | Windows Server 2025 Standard Evaluation, Server Core (installed 2026-12-31; the 180-day evaluation expires about 2027-06-29) |
| Resources | 2 vCPU, dynamic memory 1 to 4 GB |
| Disks | `C:` Windows, 60 GB (`fs01.vhdx`). `E:` Data, 40 GB (`fs01-data.vhdx`). Both in `C:\HyperV\fs01`. |
| DNS server | `10.10.20.10` (`dc01`) |
| Directory location | `OU=Servers,OU=FryLab` |
| Shares | Finance, HR, IT, Leadership, Operations, Sales, in `E:\Shares` |
| Share permissions | Administrators Full, Authenticated Users Change |
| Folder permissions | SYSTEM and Administrators Full, `DL-<Department>-RW` Modify. Inheritance is off. |

## Start and stop
- Start: `.\scripts\start-lab.ps1 -Name opn01,dc01,fs01`
- Stop: `.\scripts\stop-lab.ps1`
- Console: `vmconnect.exe localhost fs01`. There is no desktop; type `SConfig` for the menu.
- Remote PowerShell from the host: `Enter-PSSession -VMName fs01 -Credential "FRYLAB\adm-<name>"`

## Common tasks
- **Give someone access:** add them to the department's `GG-` group. For someone outside the department, add them to `DL-<Department>-RW`. They must sign out and back in.
- **See who has a file open:** `Get-SmbOpenFile`
- **Add a department:** SOP-007, steps 6 and 7.

## Health check
1. `Get-Service LanmanServer` is `Running`.
2. `(Get-SmbShare).Name` lists all six departments.
3. `Test-ComputerSecureChannel` returns `True` (the domain trust works).
4. `Get-Volume E` is `Healthy` with free space.

## Monitoring
Not yet monitored. A check is added in Phase 6.

## Backup
Not yet configured.

## Restore
Not yet written.

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| "Access denied" for someone who should have access | Not in the group, or not signed in again since being added | Check with `Get-ADPrincipalGroupMembership <user>`, then have them sign out and in |
| Share opens but every folder is denied | Working as designed for other departments | Share permission is open; NTFS decides |
| Nobody can open any share | `dc01` is down, or DNS is wrong | `Resolve-DnsName corp.frylab.internal` on `fs01` |

## Related
`sops/SOP-007-build-file-server-and-department-shares.md`, `changes/CHG-005-file-server-and-department-shares.md`
