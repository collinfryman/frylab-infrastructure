# Lab operations policy

## Power policy
The lab runs only while you are actively working on it. When a session ends, run `scripts/stop-lab.ps1`
so every VM is shut down cleanly and the main PC's RAM is free for other use.

## RAM discipline
- Run only the VMs the current phase needs.
- Domain controllers and file servers use Server Core where possible. Exception: `dc01` uses Desktop Experience so the first domain controller can be learned with every tool visible; `fs01` uses Server Core.
- Enable Hyper-V Dynamic Memory on lab VMs.
- Always-on services belong on the spare laptop (Proxmox), not the main PC.

## Running the lab scripts
- Open PowerShell **as Administrator** and change to the repo folder.
- Windows blocks scripts by default. Allow local scripts once per user account: `Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned` (answer `Y`). Scripts marked as downloaded from the internet must still be signed. Check with `Get-ExecutionPolicy -List`.
- To allow scripts in one window only, use `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass`. It resets when the window closes, and it overrides the CurrentUser setting while the window is open.
- Start: `.\scripts\start-lab.ps1 -Name opn01,dc01`. The `-Name` parameter is required and takes VM names.
- Stop: `.\scripts\stop-lab.ps1`, then `Get-VM | Format-Table Name, State` and confirm every VM shows `Off`. (`Status` is a health check, not the power state.)
- If a VM refuses to stop, the script leaves the firewall running and names the VM. Run `Stop-VM -Name <vm> -Force`, then `.\scripts\stop-lab.ps1` again.
- Open a VM console: `vmconnect.exe localhost <vmname>`.
- PowerShell inside a VM, from the host: `Enter-PSSession -VMName <vmname> -Credential "FRYLAB\adm-<name>"`. Copy and paste work here even when they do not in the console window. Type `exit` to leave.

## Production is off limits
The live home servers are not part of the lab. Do not change them without a change record in `changes/`.

## Definition of done
A service is done when it has: a runbook, a backup that has been restored once, and a monitoring check.
