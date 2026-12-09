<#
.SYNOPSIS
  Cleanly shuts down every running lab VM so the host's RAM is freed.
.NOTES
  Run in an elevated PowerShell on the Hyper-V host. Shuts down guests gracefully,
  firewall last, then waits until all VMs are off.
#>
$ErrorActionPreference = 'Stop'

$running = Get-VM | Where-Object State -eq 'Running'
if (-not $running) { Write-Host 'No lab VMs are running.'; return }

# Shut down everything except the firewall first, then the firewall.
$firewall = $running | Where-Object Name -like 'opn*'
$others   = $running | Where-Object Name -notlike 'opn*'

foreach ($vm in $others) {
    Write-Host "Shutting down $($vm.Name)..."
    Stop-VM -Name $vm.Name -ErrorAction Continue
}
foreach ($vm in $firewall) {
    Write-Host "Shutting down $($vm.Name)..."
    Stop-VM -Name $vm.Name -ErrorAction Continue
}

$left = Get-VM | Where-Object State -ne 'Off'
if ($left) {
    Write-Warning ('Still not off: ' + ($left.Name -join ', '))
} else {
    Write-Host 'All lab VMs are off.'
}
