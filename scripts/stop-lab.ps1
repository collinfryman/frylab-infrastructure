<#
.SYNOPSIS
  Cleanly shuts down every running lab VM so the host's RAM is freed.
.NOTES
  Run in an elevated PowerShell on the Hyper-V host.
  Non-firewall VMs stop first with -Force. That closes programs left open inside the guest
  but still performs an orderly Windows shutdown (it is NOT a power-off).
  The firewall stops last, and only if every other VM stopped.
#>
$ErrorActionPreference = 'Stop'

$running = Get-VM | Where-Object State -eq 'Running'
if (-not $running) { Write-Host 'No lab VMs are running.'; return }

$firewall = $running | Where-Object Name -like 'opn*'
$others   = $running | Where-Object Name -notlike 'opn*'

$failed = @()
foreach ($vm in $others) {
    Write-Host "Shutting down $($vm.Name)..."
    try { Stop-VM -Name $vm.Name -Force -ErrorAction Stop }
    catch {
        Write-Warning "Could not stop $($vm.Name): $($_.Exception.Message)"
        $failed += $vm.Name
    }
}

if ($failed) {
    Write-Warning ('Firewall left running because these VMs did not stop: ' + ($failed -join ', '))
    return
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
