# Runbook: dc01 domain controller

| Field | Value |
|---|---|
| Host(s) | dc01.corp.frylab.internal (Hyper-V VM, Generation 2) |
| Segment / IP | Servers, `10.10.20.10/24`, gateway `10.10.20.1` (static) |
| Owner | Collin |
| Last reviewed | 2026-12-30 |

## Purpose
First domain controller, DNS server and DHCP server for `corp.frylab.internal` (NetBIOS `FRYLAB`). Holds all accounts and passwords and answers the domain's DNS. It is also the PDC emulator, so it is the domain's time authority. Group Policy and the file server (later sessions) depend on it.

## Dependencies
- `opn01` must be running first (gateway, internet path for DNS forwarding and time).
- Servers virtual switch.

## Configuration
| Item | Value |
|---|---|
| OS | Windows Server 2025 Standard Evaluation, Desktop Experience (installed 2026-12-28; the 180-day evaluation expires about 2027-06-26) |
| Resources | 2 vCPU, dynamic memory 2 to 4 GB, 60 GB disk at `C:\HyperV\dc01` |
| Checkpoints | Disabled. Never use checkpoints on a domain controller. |
| Domain | `corp.frylab.internal`, NetBIOS `FRYLAB` |
| DNS forwarders | `1.1.1.1`, `9.9.9.9` |
| DHCP | Authorized in AD. Scope `Clients` `10.10.30.0/24`: range `.100` to `.199`, router `10.10.30.1`, DNS `10.10.20.10`, domain `corp.frylab.internal`, 8-day lease. The service uses a delayed start so Active Directory loads first. Requests arrive through the relay on `opn01`. |
| Time source | `time.windows.com` and `pool.ntp.org` (NTP). The Hyper-V **Time Synchronization** integration service is **disabled** for this VM. |
| Directory | Fry Lab OUs under `OU=FryLab`: Staff (by department), Admins, Groups, Workstations, Servers, ServiceAccounts. See SOP-005. |
| Group Policy | Default Domain Policy: password and lockout rules. `WS-ScreenLock`: 15-minute lock on the Workstations OU. See SOP-006. |
| Logins | Use a named `adm-` account for admin work. `FRYLAB\Administrator` is for emergencies (password in the password manager). DSRM recovery password is separate, also in the password manager. |

## Start and stop
- Start: `.\scripts\start-lab.ps1 -Name opn01,dc01` (firewall first). If scripts are blocked, see "Running the lab scripts" in `standards/lab-operations.md`.
- Console: `vmconnect.exe localhost dc01`.
- Stop: `.\scripts\stop-lab.ps1` shuts the guest down with `Stop-VM -Force`, which closes open programs but still does an orderly Windows shutdown. Log off or close windows first if you can. Never use `Stop-VM -TurnOff` on this server; a hard power-off can damage the directory database.

## Health check
1. `Get-Service NTDS, DNS, Netlogon, KDC, DHCPServer` all `Running`.
2. `dcdiag /test:Advertising /test:LocatorCheck` both `passed`.
3. `Resolve-DnsName -Type SRV _ldap._tcp.dc._msdcs.corp.frylab.internal` names `dc01`.
4. `w32tm /query /status`: Source is an NTP server, Leap Indicator `0`.
5. After the first 24 hours, `dcdiag /q` should print nothing. `SystemLog` entries from a recent restart or update are usually noise, but read them.
6. DHCP is serving: `Get-WinEvent -FilterHashtable @{LogName='System'; Id=1044,1046,1059} -MaxEvents 5 | Format-Table TimeCreated, Id`. The newest event must be `1044`. Check this after every restart, because DHCP can start before Active Directory is ready.

## Monitoring
Not yet monitored. A check for these services is added in Phase 6.

## Backup
Not yet configured. Windows Server Backup of the system state, with a tested restore, is planned for the end of Phase 2.

## Restore
Not yet written. Date of the last successful restore test: none.

## Troubleshooting
| Symptom | Likely cause | Fix |
|---|---|---|
| Domain logins fail | DNS or time problem | Check the SRV lookup and `w32tm /query /status` before suspecting accounts |
| `dcdiag` says "not advertising as a time server" | No reliable time source | SOP-003 step 5 |
| Time Source shows `VM IC Time Synchronization Provider` | Host time sync enabled | `Disable-VMIntegrationService -VMName "dc01" -Name "Time Synchronization"` on the host |
| Clients get a `169.254` address | DHCP not serving, or the relay is down | Health check 6, then the DHCP relay section of `runbooks/opn01-firewall.md` |
| Newest DHCP event is `1059` | DHCP started before Active Directory | `Restart-Service DHCPServer` |
| Server Manager shows red Local Server and All Servers tiles | An "automatic" service is stopped | Normal if only `AppXSvc`, `edgeupdate`, `InventorySvc`, `RemoteRegistry` or `sppsvc` are stopped; they run when needed. Check with `Get-CimInstance Win32_Service -Filter "StartMode='Auto' AND State<>'Running'"`. Investigate any other name. |
| No internet from `dc01` | Servers firewall rules | CHG-002 |

## Related
`sops/SOP-002-build-dc01-windows-server.md`, `sops/SOP-003-promote-dc01-active-directory.md`, `sops/SOP-004-deploy-dhcp-with-relay.md`, `sops/SOP-005-create-ous-staff-and-admin-accounts.md`, `sops/SOP-006-set-group-policy-baseline.md`, `changes/CHG-002-servers-zone-firewall-rules.md`
