# SOP-003: Promote dc01 to a domain controller (create the corp.frylab.internal forest)

| Field | Value |
|---|---|
| Used when | Creating the Fry Lab Inc. Active Directory domain on a freshly built `dc01` |
| Time needed | About 40 minutes, including one automatic restart |
| Permissions needed | Local `Administrator` on `dc01` |
| Last tested | 2026-12-28 |

## Background (read first)
A **domain** is a company's central user database. A **forest** is the top-level container that holds one or more domains. This SOP creates a brand new forest named `corp.frylab.internal` with `dc01` as its first domain controller. After that, PCs can join the domain and staff can log in with one account anywhere.

- **The forest name is permanent.** Changing it later means rebuilding. The name comes from `standards/naming-and-ip-plan.md`.
- The domain has two names: the DNS name `corp.frylab.internal` (used by modern Windows, Kerberos and DNS) and the short NetBIOS name `FRYLAB` (a legacy 15-character name still used in logins such as `FRYLAB\jsmith`).
- A domain controller has **no local accounts**. After promotion the built-in `Administrator` becomes the domain `Administrator`, with the same password. The only local-style login left is Directory Services Restore Mode (DSRM), which uses a separate recovery password.
- DNS holds the records clients use to find the domain controller, so a healthy domain starts with healthy DNS.

## Before you start
- [ ] SOP-002 completed and its Verify section passed.
- [ ] `opn01` is running.
- [ ] Your password manager is open to save the **DSRM password**. It must differ from the `Administrator` password and must never go in this repo or in chat.

## Steps
Run everything in PowerShell (Admin) inside `dc01`.

### 1. Install the role
```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
```
Wait for `Success : True`. This adds software only and changes nothing yet.

### 2. Promote the server
```powershell
Install-ADDSForest -DomainName "corp.frylab.internal" -DomainNetbiosName "FRYLAB" -InstallDns
```
- It asks for the **SafeModeAdministratorPassword** (the DSRM password). Enter it twice, then answer **Y** to continue.
- Yellow warnings are expected. One says a DNS delegation cannot be created because the parent zone cannot be found. That is normal for a private `.internal` name: no public parent zone exists to register with.
- The server restarts by itself after about 10 minutes. Log in as `FRYLAB\Administrator` with the Administrator password. Plain `Administrator` also works because Windows assumes the machine's own domain.

### 3. Check the domain and services
```powershell
whoami
(Get-ADDomain).DNSRoot
Get-Service NTDS, DNS, Netlogon, KDC | Format-Table Name, Status
```
Expect `frylab\administrator`, `corp.frylab.internal`, and all four services `Running`.

### 4. Set DNS forwarders
```powershell
Add-DnsServerForwarder -IPAddress 1.1.1.1, 9.9.9.9
Resolve-DnsName microsoft.com
```
Why: the domain's own names are answered by `dc01`; anything else is forwarded to public resolvers. The firewall already allows this traffic (CHG-002).

### 5. Fix the time source
In a domain, one server called the **PDC emulator** is the time authority, and every other machine copies it. `dc01` holds that role, so it needs a trusted outside source. Kerberos rejects logins when clocks differ by more than 5 minutes.

On the **Hyper-V host** (your main PC, Administrator PowerShell), stop the host from pushing its clock into this VM:
```powershell
Disable-VMIntegrationService -VMName "dc01" -Name "Time Synchronization"
Get-VMIntegrationService -VMName "dc01" | Format-Table Name, Enabled
```
`Time Synchronization` must show `False`. Without this, two time providers compete and `dc01` reports "Leap Indicator 3 (not synchronized)".

Inside `dc01`:
```powershell
w32tm /config /manualpeerlist:"time.windows.com,0x8 pool.ntp.org,0x8" /syncfromflags:manual /reliable:yes /update
Restart-Service w32time
w32tm /resync /rediscover
```
Wait 30 seconds, then:
```powershell
w32tm /query /status
```
`Source` must be `time.windows.com` or `pool.ntp.org`, and `Leap Indicator` must be `0`. (`/resync /rebuild` is not a valid option; use `/rediscover`.)

### 6. Health check
```powershell
Resolve-DnsName -Type SRV _ldap._tcp.dc._msdcs.corp.frylab.internal
dcdiag /test:Advertising /test:LocatorCheck
```
The SRV record is how a PC finds a domain controller at login. It should name `dc01.corp.frylab.internal`. Both dcdiag tests must say `passed`.

## Verify
| Check | Expected |
|---|---|
| `whoami` | `frylab\administrator` |
| `(Get-ADDomain).DNSRoot` | `corp.frylab.internal` |
| NTDS, DNS, Netlogon, KDC | all `Running` |
| `Resolve-DnsName microsoft.com` | addresses returned |
| SRV lookup | `dc01.corp.frylab.internal` on port 389 |
| `w32tm /query /status` | Source is an NTP server, Leap Indicator `0` |
| `dcdiag /test:Advertising /test:LocatorCheck` | both `passed` |

## Known noise
Running the full `dcdiag /q` shortly after promotion reports failures in **SystemLog** and **DFSREvent**. They list old first-boot errors (printer extensions, TrustedInstaller, network profile service) and stay red for 24 hours even when nothing is wrong now. Re-run `dcdiag /q` the next day; it should be quiet.

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| `Get-ADDomain` errors | Promotion did not finish | Check the promotion window output; re-run step 2 only if the server is still not a domain controller (`Get-WindowsFeature AD-Domain-Services`) |
| Server Manager shows `Roles: 0` | It has not refreshed | Click the refresh arrow, then trust `Get-Service` |
| `Resolve-DnsName` says the name does not exist | Typo in the name | Check spelling; use **Clipboard > Type clipboard text** |
| Forwarding fails for internet names | Firewall rule 3 missing | See CHG-002 |
| dcdiag: "not advertising as a time server" | No reliable time source configured | Step 5 |
| `w32tm` Source is `VM IC Time Synchronization Provider` | Host time sync still enabled | Run the `Disable-VMIntegrationService` line on the host, then `w32tm /resync /rediscover` |
| `w32tm /resync /rebuild` errors | Not a valid option | Use `/rediscover` |

## Related
- `sops/SOP-002-build-dc01-windows-server.md`
- `runbooks/dc01-domain-controller.md`
- `changes/CHG-002-servers-zone-firewall-rules.md`
