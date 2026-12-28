# SOP-002: Build the first Windows Server (dc01) on Hyper-V

| Field | Value |
|---|---|
| Used when | Building or rebuilding `dc01`, the first Windows Server in Fry Lab Inc. |
| Time needed | About 45 minutes, plus the Windows install wait |
| Permissions needed | Local administrator on the Windows 11 Pro host. SOP-001 (the `opn01` firewall) already done. |
| Last tested | 2026-12-28 |

## Background (read first)
A **domain controller** is the server that stores every user account and password in a company and decides who may log in. This SOP builds the machine. SOP-003 turns it into a domain controller.

`dc01` lives in the **Servers** zone (`10.10.20.0/24`) behind the `opn01` firewall. The firewall blocks a zone that has no rules, so this SOP also opens the Servers zone to the internet while keeping it away from the other zones (see CHG-002).

Run PowerShell commands one line at a time. Do not paste lines that end in a backtick unless every line is intact.

## Before you start
- [ ] SOP-001 done: `opn01` exists and `Get-VMSwitch` lists `Servers`.
- [ ] The Windows Server 2025 **evaluation** ISO is in `C:\ISOs` (the file name contains `SERVER_EVAL`). Free from the Microsoft Evaluation Center.
- [ ] 60 GB free on `C:` and 4 GB of free RAM, on top of the 4 GB that `opn01` uses.
- [ ] A password manager is open. You will create the `Administrator` password here and a separate recovery password in SOP-003. Never put either in this repo or in chat.
- [ ] You have about two hours. **The 180-day evaluation clock starts at install and cannot be paused.** A server installed on 2026-12-28 expires about 2027-06-26.

## Steps

### 1. Start the firewall
In an elevated PowerShell, from the repo folder:
```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\start-lab.ps1 -Name opn01
```
Why: Windows blocks scripts by default. The first line allows scripts in this window only; it resets when you close the window. The firewall is `dc01`'s gateway, so it must run first. The script requires `-Name`.

### 2. Create the VM
```powershell
New-Item -ItemType Directory -Path "C:\HyperV\dc01"
New-VM -Name "dc01" -Generation 2 -MemoryStartupBytes 4GB -NewVHDPath "C:\HyperV\dc01\dc01.vhdx" -NewVHDSizeBytes 60GB -SwitchName "Servers" -Path "C:\HyperV"
Rename-VMNetworkAdapter -VMName "dc01" -Name "Network Adapter" -NewName "Servers"
Set-VM "dc01" -DynamicMemory -MemoryMinimumBytes 2GB -MemoryMaximumBytes 4GB -AutomaticCheckpointsEnabled $false
Set-VMProcessor "dc01" -Count 2
$iso = (Get-ChildItem "C:\ISOs\*SERVER_EVAL*.iso").FullName
Add-VMDvdDrive -VMName "dc01" -Path $iso
Set-VMFirmware "dc01" -FirstBootDevice (Get-VMDvdDrive -VMName "dc01")
Get-VM "dc01" | Format-List Name, Generation, State, ProcessorCount
```
The last line should show `Generation : 2`, `State : Off`, `ProcessorCount : 2`.

Why these choices:
- **Generation 2** is the normal type for Windows Server (the Generation 2 problem in SOP-001 was specific to OPNsense).
- **Dynamic memory 2 to 4 GB** follows the lab RAM policy in `standards/lab-operations.md`.
- **No automatic checkpoints.** Rolling a domain controller back to a checkpoint can corrupt Active Directory replication. Backups are the safety net for a DC, not checkpoints.
- **Servers switch** puts it in the Servers zone.

### 3. Install Windows Server
```powershell
Start-VM "dc01"
vmconnect.exe localhost dc01
```
1. When the console shows **"Press any key to boot from CD or DVD..."**, click in the window and press a key at once. Generation 2 VMs wait only a few seconds. If you miss it, the VM tries a network boot and fails. Before anything is installed it is safe to run `Stop-VM "dc01" -TurnOff` and start again.
2. Language settings: English (United States), then Next.
3. Setup option: **Install Windows Server**.
4. Activation: **I don't have a product key** (this is an evaluation copy).
5. Edition: **Windows Server 2025 Standard Evaluation (Desktop Experience)**. Do not pick the one without "(Desktop Experience)": that is Server Core, which has no desktop.
6. Accept the license terms. Install type: **Custom: Install Windows Server only**.
7. Select the single 60 GB "Drive 0 Unallocated Space" and click Next.
8. The VM restarts by itself after the file copy. If "Press any key to boot from CD or DVD" appears again, **do not press anything**. Let it time out so it boots from the disk. Pressing a key restarts the installer.
9. Set a password for the built-in `Administrator`. Save it in the password manager first. In the console window use **Action > Ctrl+Alt+Delete** to sign in.

Desktop Experience is a documented exception to the "Server Core where possible" rule, so a first-time admin can see every tool. Many companies run domain controllers as Server Core and manage them remotely; `fs01` will use Server Core.

### 4. Name the server
In PowerShell (Admin) inside `dc01`:
```powershell
Rename-Computer -NewName "dc01" -Restart
```
Why now: Active Directory records the server's name. Renaming a domain controller after promotion is painful, so name it first.

### 5. Address, DNS and timezone
After the restart, log in, open PowerShell (Admin), and check the adapter name first:
```powershell
Get-NetAdapter | Format-Table Name, Status
```
It is usually `Ethernet`. If not, use the name shown in the next lines.
```powershell
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 10.10.20.10 -PrefixLength 24 -DefaultGateway 10.10.20.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 10.10.20.10
Set-TimeZone -Id "Eastern Standard Time"
```
Why: every other machine will be told to find the domain controller at this address, so it must never change. This is one of the two allowed static-address exceptions (the other is the firewall). DNS points at itself because `dc01` will host the domain's DNS in SOP-003. The timezone matters because log timestamps must line up and Kerberos logins fail if clocks differ by more than 5 minutes.

### 6. Open the Servers zone on the firewall
Do `changes/CHG-002-servers-zone-firewall-rules.md`, then continue below.

## Verify
In `dc01` PowerShell:
```powershell
hostname
Get-NetIPAddress -InterfaceAlias "Ethernet" -AddressFamily IPv4 | Format-Table IPAddress, AddressState
Test-NetConnection 10.10.20.1
Test-NetConnection 1.1.1.1 -Port 443
Test-NetConnection 10.10.20.1 -Port 443
```
| Check | Expected |
|---|---|
| `hostname` | `dc01` |
| Address state | `10.10.20.10` and `Preferred` |
| Ping the firewall | `PingSucceeded : True` |
| Port 443 to 1.1.1.1 | `TcpTestSucceeded : True` |
| Port 443 to the firewall | `TCP connect ... failed`. **This failure is correct**: servers may not open the firewall's admin page. |

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| Console shows a network boot attempt instead of the installer | Missed the "Press any key" prompt | `Stop-VM "dc01" -TurnOff` (safe before install), `Start-VM "dc01"`, press a key at once |
| Installer starts again after the first restart | A key was pressed at the second "Press any key" prompt | Restart the VM and let that prompt time out |
| Adapter is not called `Ethernet` | Different name on this build | Use the name from `Get-NetAdapter` |
| Ping to `10.10.20.1` fails | Rule 1 missing, rules not applied, or wrong address | Check CHG-002 and click Apply changes; check `Get-NetIPAddress` |
| Ping works but port 443 to `1.1.1.1` fails | Rule 3 missing or placed above rule 2 | Rule order must be 1, 2, 3 |
| Port 443 to `10.10.20.1` succeeds | Rule 2 missing or below rule 3 | Fix the rule order |
| Commands show odd characters such as an extra underscore | Typing into the VM window dropped or changed keys | Copy the command on the host, then use **Clipboard > Type clipboard text** in the VM window |

## Related
- `sops/SOP-003-promote-dc01-active-directory.md`
- `changes/CHG-002-servers-zone-firewall-rules.md`
- `runbooks/dc01-domain-controller.md`
- `standards/naming-and-ip-plan.md`
