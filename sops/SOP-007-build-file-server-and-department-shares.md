# SOP-007: Build a file server and department shares

| Field | Value |
|---|---|
| Used when | Building `fs01`, or adding a department share |
| Time needed | About 90 minutes, including updates |
| Permissions needed | Administrator on the Hyper-V host, domain administrator |
| Last tested | 2026-12-31 |

## Background (read first)
- **Server Core** is Windows Server without a desktop. Less is installed, so there is less to patch and attack.
- **Two disks:** Windows on one, company files on the other. Windows can be rebuilt without touching the files.
- **Two kinds of group:** `GG-<Department>` holds people. `DL-<Department>-RW` holds the permission on a folder. The first goes inside the second, and folder permissions never name a person.
- **Two locks on a share:** the share permission (front door) and the NTFS permission (each cabinet). Windows applies the stricter of the two. We keep the share open to signed-in staff and control access with NTFS only.

**Network impact:** none on the home network. The new VM connects only to the private Servers switch.

## Before you start
- [ ] SOP-005 completed: OUs and `GG-` groups exist.
- [ ] `opn01` and `dc01` are running.
- [ ] A free address in the Servers zone, `.20` to `.99`. Record it in `standards/naming-and-ip-plan.md`.

## Steps

### 1. Create the VM
On the **Hyper-V host**, PowerShell (Admin):
```powershell
New-VM -Name "fs01" -Generation 2 -MemoryStartupBytes 2GB -NewVHDPath "C:\HyperV\fs01\fs01.vhdx" -NewVHDSizeBytes 60GB -SwitchName "Servers" -Path "C:\HyperV"
New-VHD -Path "C:\HyperV\fs01\fs01-data.vhdx" -SizeBytes 40GB -Dynamic
Add-VMHardDiskDrive -VMName "fs01" -Path "C:\HyperV\fs01\fs01-data.vhdx"
Set-VM "fs01" -DynamicMemory -MemoryMinimumBytes 1GB -MemoryMaximumBytes 4GB -AutomaticCheckpointsEnabled $false
Set-VMProcessor "fs01" -Count 2
Get-VMHardDiskDrive -VMName "fs01" | Format-Table VMName, Path
```
Expect two disks.

### 2. Install Windows Server Core
```powershell
$iso = (Get-ChildItem "C:\ISOs\*SERVER_EVAL*.iso").FullName
Add-VMDvdDrive -VMName "fs01" -Path $iso
Set-VMFirmware "fs01" -FirstBootDevice (Get-VMDvdDrive -VMName "fs01")
vmconnect.exe localhost fs01
Start-VM "fs01"
```
1. Click in the window and tap the spacebar until the installer loads.
2. Edition: **Windows Server 2025 Standard Evaluation**, without "(Desktop Experience)".
3. Disk: the 60 GB one.
4. After the restart, do not press a key at the DVD prompt. Set the local Administrator password.

### 3. Set the address
In the `fs01` window, choose `15` in SConfig to reach PowerShell:
```powershell
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 10.10.20.20 -PrefixLength 24 -DefaultGateway 10.10.20.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 10.10.20.10
Resolve-DnsName corp.frylab.internal
```
Expect `10.10.20.10`. Do not continue until DNS works, because the domain join depends on it.

### 4. Name it, then join the domain
```powershell
Set-TimeZone -Id "Eastern Standard Time"
Rename-Computer -NewName "fs01" -Restart
```
After the restart, check that `hostname` says `fs01`, then:
```powershell
Add-Computer -DomainName "corp.frylab.internal" -OUPath "OU=Servers,OU=FryLab,DC=corp,DC=frylab,DC=internal" -Credential "FRYLAB\adm-<name>" -Restart
```
Sign in as `FRYLAB\adm-<name>` from now on.

### 5. Prepare the data disk
```powershell
Get-Disk | Where-Object PartitionStyle -eq RAW | Set-Disk -IsOffline $false
Get-Disk | Where-Object PartitionStyle -eq RAW | Set-Disk -IsReadOnly $false
Get-Disk | Where-Object PartitionStyle -eq RAW | Initialize-Disk -PartitionStyle GPT
Get-Disk | Where-Object Size -eq 40GB | New-Partition -DriveLetter E -UseMaximumSize | Format-Volume -FileSystem NTFS -NewFileSystemLabel "Data"
```
`RAW` matches only disks that were never set up, so the Windows disk is not touched.

### 6. Create the permission groups
From the host, connect to `dc01`. Pasting works in this window, which it may not in the VM's own window.
```powershell
Enter-PSSession -VMName dc01 -Credential "FRYLAB\adm-<name>"
```
```powershell
$depts = "Finance","HR","IT","Leadership","Operations","Sales"
foreach ($d in $depts) {
  New-ADGroup -Name "DL-$d-RW" -GroupScope DomainLocal -Path "OU=Groups,OU=FryLab,DC=corp,DC=frylab,DC=internal"
  Add-ADGroupMember "DL-$d-RW" -Members "GG-$d"
}
exit
```

### 7. Create, lock and share the folders
```powershell
Enter-PSSession -VMName fs01 -Credential "FRYLAB\adm-<name>"
```
```powershell
$depts = "Finance","HR","IT","Leadership","Operations","Sales"
Install-WindowsFeature FS-FileServer
foreach ($d in $depts) {
  New-Item -ItemType Directory -Path "E:\Shares\$d"
  icacls "E:\Shares\$d" /inheritance:r /grant "SYSTEM:(OI)(CI)F" "Administrators:(OI)(CI)F" "FRYLAB\DL-$d-RW:(OI)(CI)M"
  New-SmbShare -Name $d -Path "E:\Shares\$d" -FullAccess "Administrators" -ChangeAccess "Authenticated Users"
}
(Get-SmbShare).Name
exit
```
`F` is full control and `M` is modify (create, edit and delete, but not change permissions).

### 8. Install updates
In the `fs01` window: `SConfig`, `6`, `1`, `A`. Restart if asked.

## Verify
Test as an ordinary member of staff. An admin account can open everything, so it proves nothing. Reset one person's password first (SOP-005). They must not have "must change password" set during the test.
```powershell
Enter-PSSession -VMName dc01 -Credential "FRYLAB\adm-<name>"
```
```powershell
$pw = Read-Host "Password for the test user" -AsSecureString
```
```powershell
$user = New-Object PSCredential "FRYLAB\awhitlock", $pw
New-PSDrive -Name F -PSProvider FileSystem -Root "\\fs01\Finance" -Credential $user
"Budget notes" | Out-File F:\budget.txt
(Get-Acl F:\budget.txt).Owner
New-PSDrive -Name S -PSProvider FileSystem -Root "\\fs01\Sales" -Credential $user
dir S:\
```
- The Finance file is saved, and its owner is the test user.
- `dir S:\` says **access denied**. Connecting to the share itself succeeds. That is expected: the lock is checked when the user opens something, so always test by opening or saving.

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| Domain join: "The user name or password is incorrect" | Wrong password, or the local Administrator password was typed | Use the `adm-` account's domain password. The account locks after 10 wrong tries. |
| `Set-Disk` cannot convert "IsOffline" to a number | The dash before `-IsOffline` is missing | Retype it with the dash |
| "The password does not meet the length, complexity, or history requirement" | Shorter than 14 characters or too simple | Choose a longer one (SOP-006) |
| A test user can open another department's folder | Wrong group membership or folder permissions | `icacls E:\Shares\<Department>` should list only SYSTEM, Administrators and `DL-<Department>-RW` |

## Rollback
Remove a share with `Remove-SmbShare -Name <Department>`. The folder and its files stay.

## Related
`runbooks/fs01-file-server.md`, `changes/CHG-005-file-server-and-department-shares.md`, `standards/naming-and-ip-plan.md`
