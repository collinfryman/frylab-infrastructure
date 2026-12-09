# Incident: Home internet outage after opening the OPNsense download

| Field | Value |
|---|---|
| Date | 2026-12-09 |
| Duration | Not recorded (resolved before 12:39 local time) |
| Systems affected | All home network devices (internet access), including a household member's work video meeting |
| Planned drill or real failure | Real failure, unplanned |

## Summary
Immediately after downloading the OPNsense installer and double-clicking the downloaded file on the main PC, internet access dropped for the whole home network. Restarting the home router (TP-Link AX1500) restored service. The cause was not determined and may be a coincidence. No lab VMs or virtual switches existed yet, and Hyper-V had already been enabled before this incident.

## Timeline
| Time | Event |
|---|---|
| Unknown, shortly before 12:39 | Downloaded the OPNsense installer (compressed .iso.bz2 file) to the main PC |
| Unknown | Double-clicked the downloaded file; shortly afterward internet access dropped on the whole network |
| Unknown | Restarted the home router |
| Before 12:39 | Internet access restored |

## Root cause
Undetermined. Observations:
- Opening a downloaded installer image does not normally generate network traffic, so a direct cause is not apparent.
- Restarting only the router fixed it, which points to the router or the ISP connection rather than the main PC.
- No lab network changes had been made (no virtual switches, no VMs).
- Not yet checked: router system log for the time of the drop, whether the modem or Xfinity reported an outage, and whether the main PC lost its address at the same moment.

## Fix
Restarted the home router.

## What worked / what did not
- Worked: restarting the router restored service.
- Did not: no diagnostics were captured before the restart, so the cause cannot be confirmed after the fact.

## Prevention
- Before any lab step that touches network adapters, check that nobody in the household is in a meeting, and keep the router admin page open.
- Keep all lab segments on private Hyper-V switches. Only the firewall VM's WAN interface may connect to the home network, as a normal DHCP client. Never connect the firewall's LAN-side interfaces to the home network, because OPNsense runs a DHCP server by default and could disrupt other devices.
- If an outage recurs, capture before restarting: `ipconfig /all` and `ping 1.1.1.1` from the main PC, the router's system log, and a note of whether the modem lights changed.
- Record the time of any outage in the build log so it can be matched against changes.

(No blame. Describe systems and decisions, not people.)
