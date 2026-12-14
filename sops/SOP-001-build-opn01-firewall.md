# SOP-001: Build the Fry Lab firewall (opn01) on Hyper-V

| Field | Value |
|---|---|
| Used when | Building or rebuilding the lab firewall and the four network zones from nothing |
| Time needed | About 60 minutes |
| Permissions needed | Local administrator on the Windows 11 Pro host, Hyper-V enabled |
| Last tested | 2026-12-14 |

## Background (read first)
Companies split their network into zones and put a firewall between them. If one zone is compromised, the attacker is still blocked from the others. This SOP builds that: four zones (Management, Servers, Clients, DMZ) joined by one OPNsense firewall VM named `opn01`.

You will use **PowerShell as Administrator** for the Windows side and the **VM console** for the firewall side. Type commands one block at a time. Do not paste a block that has line-continuation characters unless every line is intact.

## Before you start
- [ ] Windows 11 Pro with Hyper-V turned on (`Get-VMSwitch` runs without error).
- [ ] At least 25 GB free on `C:` and 4 GB of RAM free.
- [ ] `OPNsense-26.7-dvd-amd64.iso` in `C:\ISOs`. Use the **dvd** image, not the `vga` or `serial` USB image: Hyper-V cannot boot those as a DVD. The download is a `.bz2`; unpack it with 7-Zip.
- [ ] Verify the download: `Get-FileHash C:\ISOs\OPNsense-26.7-dvd-amd64.iso -Algorithm SHA256` and compare with the checksum file on the same mirror folder.
- [ ] A password manager ready to store the new root password. Never put it in this repo or in chat.

## Steps

### 1. Create the virtual switches
```powershell
New-VMSwitch -Name "Management" -SwitchType Internal
New-VMSwitch -Name "Servers" -SwitchType Private
New-VMSwitch -Name "Clients" -SwitchType Private
New-VMSwitch -Name "DMZ" -SwitchType Private
Get-VMSwitch | Format-Table Name, SwitchType
```
Why: a **Private** switch only connects VMs to each other. **Internal** also lets the host PC plug in, which is how the admin PC reaches the firewall. Neither touches your physical network. Hyper-V already provides a fifth switch, **Default Switch** (NAT), used as the firewall's outside connection.

### 2. Create the firewall VM
```powershell
New-Item -ItemType Directory -Path "C:\HyperV\opn01"
New-VM -Name "opn01" -Generation 1 -MemoryStartupBytes 4GB -NewVHDPath "C:\HyperV\opn01\opn01.vhdx" -NewVHDSizeBytes 20GB -SwitchName "Default Switch" -Path "C:\HyperV"
Set-VM "opn01" -StaticMemory -AutomaticCheckpointsEnabled $false
Set-VMProcessor "opn01" -Count 1
Rename-VMNetworkAdapter -VMName "opn01" -Name "Network Adapter" -NewName "WAN"
Add-VMNetworkAdapter -VMName "opn01" -SwitchName "Management" -Name "Management"
Add-VMNetworkAdapter -VMName "opn01" -SwitchName "Servers" -Name "Servers"
Add-VMNetworkAdapter -VMName "opn01" -SwitchName "Clients" -Name "Clients"
Add-VMNetworkAdapter -VMName "opn01" -SwitchName "DMZ" -Name "DMZ"
Set-VMDvdDrive -VMName "opn01" -Path "C:\ISOs\OPNsense-26.7-dvd-amd64.iso"
Set-VMBios "opn01" -StartupOrder @("CD","IDE","LegacyNetworkAdapter","Floppy")
Get-VMNetworkAdapter -VMName "opn01" | Format-Table Name, SwitchName
```
Why these choices: Generation 1 (Generation 2 booted into a reboot loop on this host), fixed 4 GB RAM (2 GB failed to boot the installer), no automatic checkpoints (checkpoints are not backups and slow the disk). The adapter **order matters**: it decides the interface names inside OPNsense.

### 3. Install OPNsense
1. `Start-VM "opn01"` then `vmconnect.exe localhost "opn01"`.
2. Wait for the `login:` prompt. Log in as `installer`, password `opnsense` (public live-media credentials).
3. Keymap: default. Install type: **UFS**, guided partitioning, the 20 GB disk.
4. Set a **new root password** and store it in your password manager.
5. Choose **Complete Install**, then **Halt now** (not Reboot).

### 4. Remove the installer disc, then boot from disk
Wait until the VM shows **Off**, then:
```powershell
Set-VMDvdDrive -VMName "opn01" -Path $null
Start-VM "opn01"
```
Never eject the disc while the installer is still running, and never hard-power-off the VM (`Stop-VM -TurnOff`) unless it is hung. Both cause disk errors.

### 5. Assign the interfaces (console menu option 1)
Answer `n` to LAGGs and `n` to VLANs, then enter:

| Prompt | Enter | Zone |
|---|---|---|
| WAN | `hn0` | Default Switch (outside) |
| LAN | `hn1` | Management |
| OPT1 | `hn2` | Servers |
| OPT2 | `hn3` | Clients |
| OPT3 | `hn4` | DMZ |

Confirm with `y`. OPNsense will guess the wrong order on first boot; this step fixes it. If you are unsure, run `Get-VMNetworkAdapter -VMName "opn01" | Format-Table Name, MacAddress` and compare MACs (Hyper-V prints them without colons).

### 6. Give each interface its address (console menu option 2)
Repeat for each interface. For all four: DHCP `n`, no upstream gateway, IPv6 DHCP `n`, no IPv6 address, DHCP server `n`, keep HTTPS.

| Interface | IPv4 | Prefix |
|---|---|---|
| LAN (Management) | 10.10.10.1 | 24 |
| OPT1 (Servers) | 10.10.20.1 | 24 |
| OPT2 (Clients) | 10.10.30.1 | 24 |
| OPT3 (DMZ) | 10.10.40.1 | 24 |

The WAN takes an address from the Default Switch automatically (a `172.x` address).

### 7. Connect the admin PC to the Management zone
```powershell
New-NetIPAddress -InterfaceAlias "vEthernet (Management)" -IPAddress 10.10.10.2 -PrefixLength 24
Test-NetConnection 10.10.10.1 -Port 443
```
Do **not** add a default gateway: it could redirect normal internet traffic into the lab. `TcpTestSucceeded : True` means the firewall is reachable.

### 8. Run the web setup wizard
Open `https://10.10.10.1`, accept the self-signed certificate warning, log in as `root`. In the wizard:
- Hostname `opn01`, domain `corp.frylab.internal`, DNS `1.1.1.1` and `9.0.0.9`, leave "Override DNS" unchecked.
- Timezone `America/New_York`.
- WAN: type DHCP, **uncheck "Block RFC1918 Private Networks"** (the lab WAN is a private address), leave "Block bogon networks" checked.
- LAN: leave `10.10.10.1/24` unchanged.
- Finish with **Reload**. The page goes blank for about 20 seconds.

### 9. Test and back up
1. Interfaces > Diagnostics > Ping: ping `1.1.1.1`. Expect replies.
2. System > Configuration > Backups > Download configuration.
3. Store the XML file **outside the repo**. It contains secrets.

## Verify
- Dashboard shows all five interfaces up with the addresses above and all services green.
- Ping to `1.1.1.1` from the firewall succeeds with 0% loss.
- `Test-NetConnection 10.10.10.1 -Port 443` succeeds from the admin PC.
- A configuration backup exists outside the repo, and a test restore of it has succeeded (add a marker change, restore, confirm the marker is gone).

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| Boot shows `vm_fault: pager read error (init)` | Install disc ejected while the installer was running | Power off, then boot from disk |
| Reboot loop right after the boot menu (Generation 2 VM) | Gen 2 / FreeBSD boot issue on this host | Rebuild as Generation 1 (step 2) |
| Kernel panic `unionfs` in the installer | Too little RAM or a damaged ISO | Use 4 GB RAM; recheck the SHA256 |
| `Enter full pathname of shell` prompt | Disk was not shut down cleanly | Press Enter, run `fsck -y /`, then `exit` |
| Installer reruns after reboot | ISO still first in boot order | Eject the ISO (step 4) |
| Cannot reach `10.10.10.1` | Management switch is Private, or admin NIC has no address | Check step 1 and step 7 |

## Related
- `standards/naming-and-ip-plan.md`
- `runbooks/opn01-firewall.md`
- `changes/CHG-001-phase1-firewall-and-segmentation.md`
- `build-log/2026-12-14-phase1-switches-and-opn01.md`
