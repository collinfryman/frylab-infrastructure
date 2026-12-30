# SOP-004: Deploy DHCP on dc01 with a relay on opn01

| Field | Value |
|---|---|
| Used when | Giving a network zone automatic addresses from the central Windows DHCP server |
| Time needed | About 45 minutes |
| Permissions needed | `FRYLAB\Administrator` on `dc01`, `root` on `opn01`, Administrator on the Hyper-V host for the test VM |
| Last tested | 2026-12-29 |

## Background (read first)
**DHCP** gives each PC its address, gateway and DNS server automatically, so nobody types them in by hand. Three terms matter here:

- **Scope:** the pool of addresses for one network, plus the settings handed out with them.
- **Authorization:** a domain-joined Windows DHCP server does not hand out addresses until an administrator approves it in Active Directory. This helps prevent accidental "rogue" Windows DHCP servers. It does not stop a non-Windows device, such as a home router someone plugs in.
- **Relay:** a new PC has no address, so it broadcasts its request to its own network. Broadcasts stop at the firewall. The relay on `opn01` listens in the Clients zone and passes the request to `dc01` in the Servers zone. One DHCP server can then serve many networks.

The address range comes from `standards/naming-and-ip-plan.md`: `.100` to `.199`, Clients segment only.

**Network impact:** none on the home network. Every step is on private lab switches.

## Before you start
- [ ] SOP-003 completed. `dc01` is a healthy domain controller.
- [ ] `opn01` and `dc01` are running.
- [ ] `dcdiag /q` on `dc01` shows nothing worse than `SystemLog` entries from a recent restart.

## Steps

### 1. Install and authorize DHCP
In PowerShell (Admin) on `dc01`:
```powershell
Install-WindowsFeature DHCP -IncludeManagementTools
Add-DhcpServerSecurityGroup
Restart-Service DHCPServer
Add-DhcpServerInDC -DnsName "dc01.corp.frylab.internal" -IPAddress 10.10.20.10
```
The last command is the authorization. "Not authorized" errors in the System log from before it ran are expected.

### 2. Create the Clients scope
```powershell
Add-DhcpServerv4Scope -Name "Clients" -StartRange 10.10.30.100 -EndRange 10.10.30.199 -SubnetMask 255.255.255.0 -State Active
Set-DhcpServerv4OptionValue -ScopeId 10.10.30.0 -Router 10.10.30.1 -DnsServer 10.10.20.10 -DnsDomain "corp.frylab.internal"
Get-DhcpServerInDC
Get-DhcpServerv4Scope
Get-DhcpServerv4OptionValue -ScopeId 10.10.30.0
```
DNS must point at `dc01`, because PCs use DNS to find the domain at login. The lease length is the Windows default of 8 days.

### 3. Turn off the firewall's own DHCP service
In the `opn01` web interface, open **Services > Dnsmasq DNS & DHCP > General**, untick **Enable** and click **Apply**.

Why: Dnsmasq is on by default in OPNsense 26.7 and uses the same port as the relay (UDP 67). `dc01` should also be the only system handing out addresses.

### 4. Set up the relay
Open **Services > DHCRelay > Configuration**.
1. Under **Destinations**, click **+**. Name `dc01`, Server `10.10.20.10`. Save.
2. Under **Relays**, click **+**. Tick **Enabled**, Interface `Clients`, Destination `dc01`. Leave the rest at default. Save.
3. Click **Apply**. The relay's Status must be green.

### 5. Add two firewall rules
**Firewall > Rules**, orange **+**. Both are action Pass, direction In, IPv4, protocol UDP, source port any, destination port `67`.

| Interface | Source | Destination | Description |
|---|---|---|---|
| Servers | `10.10.20.10` | This Firewall | dc01 may answer the DHCP relay |
| Clients | Clients network | `10.10.20.10` | Clients may renew DHCP leases |

The Servers rule must sit **above** "Servers cannot reach other zones or home LAN", because the first match wins. To move it, tick the rule, then click the left arrow in the Commands column of the block rule's row.

The Clients rule exists because a PC that already has an address renews it with `dc01` directly, not through the relay.

Click **Apply**, then download a configuration backup and store it outside the repo.

### 6. Confirm DHCP is authorized and serving
On `dc01`:
```powershell
Get-WinEvent -FilterHashtable @{LogName='System'; Id=1044,1046,1059} -MaxEvents 5 | Format-Table TimeCreated, Id
```
The newest event is at the top. It must be `1044` (authorized and serving). `1046` means not authorized. `1059` means DHCP could not find Active Directory. A `Running` service alone does not prove that DHCP is serving.

### 7. Test with a throwaway VM
On the Hyper-V host, PowerShell (Admin):
```powershell
New-VM -Name "dhcptest" -Generation 2 -MemoryStartupBytes 4GB -NoVHD -SwitchName "Clients" -Path "C:\HyperV"
$iso = (Get-ChildItem "C:\ISOs\*SERVER_EVAL*.iso").FullName
Add-VMDvdDrive -VMName "dhcptest" -Path $iso
Set-VMFirmware "dhcptest" -FirstBootDevice (Get-VMDvdDrive -VMName "dhcptest")
vmconnect.exe localhost dhcptest
Start-VM "dhcptest"
```
1. Click inside the console and tap the spacebar until the installer loads. The prompt lasts about 5 seconds.
2. At the language screen press **Shift+F10**, then run `wpeinit` and `ipconfig /all`.

The VM has no disk, so nothing is installed and no evaluation clock starts.

### 8. Clean up
On the host. This permanently deletes the test VM, so check the name first:
```powershell
Stop-VM "dhcptest" -TurnOff
Remove-VM "dhcptest" -Force
```
On `dc01`, remove the test lease (use the address the VM received):
```powershell
Remove-DhcpServerv4Lease -IPAddress 10.10.30.100
```

## Verify
| Check | Expected |
|---|---|
| `Get-DhcpServerInDC` | `dc01.corp.frylab.internal`, `10.10.20.10` |
| `Get-DhcpServerv4Scope` | `10.10.30.0`, Active, `.100` to `.199` |
| Scope options | Router `10.10.30.1`, DNS `10.10.20.10`, domain `corp.frylab.internal` |
| Newest event of 1044, 1046, 1059 | `1044` |
| Test VM `ipconfig /all` | Address in range, gateway `10.10.30.1`, **DHCP Server `10.10.20.10`** |
| `Get-DhcpServerv4Lease -ScopeId 10.10.30.0` | A lease with the test VM's MAC address |

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| Client address starts with `169.254` | No DHCP answer came back | Check the relay status is green, the order of the Servers rules, and step 6 |
| Newest event is `1059` | DHCP started before Active Directory was ready | `Restart-Service DHCPServer`, wait 20 seconds, check again. If it returns after every restart: `sc.exe config DHCPServer start= delayed-auto` |
| Newest event is `1046` | Server not authorized | Run `Add-DhcpServerInDC` from step 1 again |
| Relay status is not green | Another service is using UDP 67 | Confirm Dnsmasq is disabled (step 3) |
| Test VM shows `Start PXE over IPv4` | The DVD prompt timed out | `Stop-VM "dhcptest" -TurnOff`, start it again, click in the window, tap the spacebar |
| `New-VM`: "Missing an argument for parameter 'Path'" | The pasted command was cut off | Run the whole line again |

## Rollback
1. `opn01`: disable the relay, delete the two rules, apply. Re-enable Dnsmasq only if it is needed.
2. `dc01`: `Set-DhcpServerv4Scope -ScopeId 10.10.30.0 -State InActive`.

## Related
- `changes/CHG-003-dhcp-relay-and-rules.md`
- `runbooks/dc01-domain-controller.md`, `runbooks/opn01-firewall.md`
