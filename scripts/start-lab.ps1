<#
.SYNOPSIS
  Starts only the lab VMs you name, firewall first.
.EXAMPLE
  .\start-lab.ps1 -Name opn01,dc01,fs01
.NOTES
  Run in an elevated PowerShell on the Hyper-V host. Start only what the current phase needs.
#>
param(
    [Parameter(Mandatory)][string[]]$Name
)
$ErrorActionPreference = 'Stop'

# Firewall first, domain controllers second, everything else after.
$order = @('opn', 'dc')
$sorted = $Name | Sort-Object {
    $n = $_
    $i = 0
    foreach ($p in $order) { if ($n -like "$p*") { return $i }; $i++ }
    return $i
}

foreach ($vmName in $sorted) {
    $vm = Get-VM -Name $vmName
    if ($vm.State -ne 'Running') {
        Write-Host "Starting $vmName..."
        Start-VM -Name $vmName
        Start-Sleep -Seconds 20   # give the service time to come up before the next dependency
    }
}
Write-Host 'Requested VMs started.'
