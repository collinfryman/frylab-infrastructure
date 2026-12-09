# Lab operations policy

## Power policy
The lab runs only while you are actively working on it. When a session ends, run `scripts/stop-lab.ps1`
so every VM is shut down cleanly and the main PC's RAM is free for other use.

## RAM discipline
- Run only the VMs the current phase needs.
- Domain controllers and file servers use Server Core where possible.
- Enable Hyper-V Dynamic Memory on lab VMs.
- Always-on services belong on the spare laptop (Proxmox), not the main PC.

## Production is off limits
The live home servers are not part of the lab. Do not change them without a change record in `changes/`.

## Definition of done
A service is done when it has: a runbook, a backup that has been restored once, and a monitoring check.
