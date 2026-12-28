# 2026-12-28: Phase 2 start, dc01 and Active Directory

## Goal
Build the first Windows Server (`dc01`), open the Servers zone on the firewall, and create the `corp.frylab.internal` domain with working DNS and time.

## What I did
1. Started `opn01` with `start-lab.ps1 -Name opn01` after allowing scripts for the current PowerShell window.
2. Created `dc01` (Generation 2, 2 vCPU, dynamic memory 2 to 4 GB, 60 GB disk, Servers switch, no checkpoints). See SOP-002.
3. Installed Windows Server 2025 Standard Evaluation, Desktop Experience. The 180-day evaluation clock started today.
4. Renamed the server `dc01`, set `10.10.20.10/24` with gateway `10.10.20.1`, DNS pointing at itself, timezone Eastern.
5. Added the `RFC1918_nets` alias and three Servers-zone firewall rules on `opn01` (CHG-002), then took a new configuration backup stored outside the repo.
6. Installed the AD DS role and promoted `dc01` with `Install-ADDSForest` (SOP-003). Logged in as `FRYLAB\Administrator` after the restart.
7. Added DNS forwarders `1.1.1.1` and `9.9.9.9`. Configured NTP on the PDC emulator and disabled Hyper-V time sync for the VM.

## What went wrong
- Running `start-lab.ps1` with no `-Name` prompted for a name, and the lab name was typed instead of a VM name. The script requires `-Name opn01`.
- PowerShell blocked the lab scripts (execution policy). Fix: `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`, which lasts for one window only.
- `Get-VM | Format-Table Name, Status` showed "Operating normally" for a stopped VM. `Status` is the health check; the power state is `State`.
- `VMConnect.exe -Name` is not valid syntax. Correct: `vmconnect.exe localhost <vmname>`.
- Typos (an extra underscore, an underscore in place of a space) when typing into the VM window made two test commands fail. Using Clipboard > Type clipboard text avoids this.
- `w32tm /resync /rebuild` is not a valid option (the instructions I was given had it wrong). Correct form: `/resync /rediscover`.
- `dcdiag /q` right after promotion failed Advertising and LocatorCheck ("not advertising as a time server"). The PDC emulator had no reliable time source. After `w32tm /config ... /reliable:yes` both passed.
- `w32tm /query /status` still showed `VM IC Time Synchronization Provider` and Leap Indicator 3. The Hyper-V Time Synchronization integration service was competing with NTP. Disabled it on the host for `dc01`; Source then became `pool.ntp.org` with Leap Indicator 0.
- `dcdiag` SystemLog and DFSREvent show old first-boot errors that stay red for 24 hours.
- `stop-lab.ps1` failed to stop `dc01` ("The machine is locked and cannot be shut down without the force option", 0x800704F7) because programs were still open in its session, and then shut the firewall down anyway. Fix: `Stop-VM -Name "dc01" -Force` (an orderly guest shutdown, not a power-off). The script now stops non-firewall VMs with `-Force` and leaves the firewall running if any of them fails to stop.

## Result
- `dc01` is a working domain controller for `corp.frylab.internal` (NetBIOS `FRYLAB`).
- Services NTDS, DNS, Netlogon and KDC running. SRV record `_ldap._tcp.dc._msdcs` resolves to `dc01` (`10.10.20.10`). `microsoft.com` resolves through the forwarders.
- `dcdiag /test:Advertising /test:LocatorCheck` passed. Time source is `pool.ntp.org`, Leap Indicator 0.
- Firewall tests from `dc01`: ping to the gateway and TCP 443 to `1.1.1.1` succeed; TCP 443 to the firewall fails as intended.

## Open items
- Re-run `dcdiag /q` at the start of the next session; it should be quiet after 24 hours.
- Phase 2 is not complete. Still to do: DHCP with relay, OUs, users, groups and Group Policy, the `fs01` file server, and a Windows Server Backup with a tested restore.
- Monitoring check for `dc01` comes in Phase 6.

## Documentation produced
- `sops/SOP-002-build-dc01-windows-server.md`
- `sops/SOP-003-promote-dc01-active-directory.md`
- `changes/CHG-002-servers-zone-firewall-rules.md`
- `runbooks/dc01-domain-controller.md`

## Next
DHCP on `dc01` and DHCP relay on `opn01` so Clients-zone machines get addresses across the firewall.
