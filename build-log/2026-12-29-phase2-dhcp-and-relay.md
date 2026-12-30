# 2026-12-29: Phase 2, DHCP and relay

## Goal
Give machines in the Clients zone automatic addresses from `dc01`, across the firewall.

## What I did
1. Started the lab with `start-lab.ps1 -Name opn01,dc01` and checked `dc01`. No unexpected-shutdown events (6008), so the previous shutdown was clean.
2. Installed the DHCP role on `dc01`, authorized it in Active Directory, and created the Clients scope `10.10.30.100` to `.199` (SOP-004).
3. Installed the December 2026 Windows updates on `dc01` and restarted it.
4. Disabled Dnsmasq on `opn01`, added a DHCP relay from Clients to `10.10.20.10`, and added two UDP 67 rules (CHG-003).
5. Took a new `opn01` configuration backup, stored outside the repo. The saved file was checked and contains the relay, both rules in the right order, and Dnsmasq disabled.
6. Tested with a diskless VM, `dhcptest`, booted from the Windows Server ISO in the Clients zone.

## What went wrong
- `vmconnect.exe -Name dc01` did not open the console. Correct form: `vmconnect.exe localhost dc01`. This is the second time, so it is worth remembering.
- Dnsmasq was enabled on `opn01` by default, although DHCP was declined during the console setup. It uses the same port as the relay, so it was disabled first.
- `dcdiag /q` failed SystemLog. The entries were: DHCP not authorized at 16:58 (before the authorize command was run), a Windows Terminal update failure, Windows Update not stopping cleanly during the restart, and event 1059 at 17:11.
- Event 1059 ("failed to see a directory server") appeared after the restart, because DHCP started before Active Directory was ready. A 1044 (authorized) was logged in the same second, so DHCP had probably recovered by itself. `Restart-Service DHCPServer` gave a clean 1044 at 17:31.
- `New-VM` failed with "Missing an argument for parameter 'Path'" because the pasted line was cut off. Running the whole line fixed it.
- `dhcptest` missed the "press any key" prompt and tried PXE (network boot). Fixed by powering it off, starting it again and tapping the spacebar.

## Result
- The test VM received `10.10.30.100`, gateway `10.10.30.1`, DNS `10.10.20.10`, from DHCP server `10.10.20.10`.
- `dc01` showed a matching active lease with the same MAC address, expiring 2027-01-06.
- `dhcptest` and its lease were removed after the test. The remaining updates were installed and `dc01` was restarted.
- The rewritten `stop-lab.ps1` from 2026-12-28 passed its first real test: `dc01` shut down first, then `opn01`, and it reported all lab VMs off.
- NTDS, DNS, Netlogon, KDC and DHCPServer all running. Time source `pool.ntp.org`.

## Open items
- At the next startup, check for event 1059 with no 1044 after it. If that happens, set DHCP to a delayed start.
- Lease renewal through the new Clients rule is not tested on its own. Check it in Phase 3.
- Clients need more firewall rules before a PC can join the domain.
- Server Manager showed red Local Server and All Servers tiles at 17:41, before the last update restart. Check them at the next startup.

## Documentation produced
- `sops/SOP-004-deploy-dhcp-with-relay.md`
- `changes/CHG-003-dhcp-relay-and-rules.md`
- Updated: both runbooks, the IP plan, CHG-002 and the README status

## Next
Session D: organizational units, users, groups and Group Policy.
