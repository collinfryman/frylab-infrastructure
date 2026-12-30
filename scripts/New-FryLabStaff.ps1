<#
.SYNOPSIS
  Creates Fry Lab staff accounts and department groups from a CSV file.
.DESCRIPTION
  For each row: creates a user (first initial + last name) in the matching OU under
  OU=Staff,OU=FryLab, and adds it to the department group GG-<Department>.
  Each account gets a random password that is never shown or saved, so nobody can log in
  until IT resets the password for that person.
  Safe to run again: accounts, groups and memberships that already exist are skipped.
.EXAMPLE
  .\New-FryLabStaff.ps1 -CsvPath .\staff.csv -WhatIf
  Shows what would be created without changing anything.
.EXAMPLE
  .\New-FryLabStaff.ps1 -CsvPath .\staff.csv
.NOTES
  Run on a domain controller as a domain administrator, after the FryLab OUs exist.
  The UPN suffix must already be added to the forest (Set-ADForest -UPNSuffixes).
  The staff in staff.csv are fictional, except the lab owner.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)][string]$CsvPath,
    [string]$UpnSuffix = 'frylab.internal'
)
$ErrorActionPreference = 'Stop'
Import-Module ActiveDirectory

$domain   = Get-ADDomain
$root     = "OU=FryLab,$($domain.DistinguishedName)"
$groupsOU = "OU=Groups,$root"
$staff    = @(Import-Csv -Path $CsvPath)

function New-RandomPassword {
    # 24 random bytes as text, plus one of each character type to meet complexity rules.
    $bytes = New-Object byte[] 24
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($bytes)
    $rng.Dispose()
    ConvertTo-SecureString -String ([Convert]::ToBase64String($bytes) + 'aA1!') -AsPlainText -Force
}

# Check the whole file before changing anything.
$names = $staff | ForEach-Object { ($_.FirstName.Substring(0, 1) + $_.LastName).ToLower() }
$duplicates = @($names | Group-Object | Where-Object { $_.Count -gt 1 })
if ($duplicates.Count -gt 0) { throw "Duplicate usernames in the CSV: $($duplicates.Name -join ', ')" }
$departments = @($staff.Department | Sort-Object -Unique)
foreach ($dept in $departments) {
    Get-ADOrganizationalUnit -Identity "OU=$dept,OU=Staff,$root" | Out-Null   # stops here if an OU is missing
}

foreach ($dept in $departments) {
    $group = "GG-$dept"
    if (-not (Get-ADGroup -Filter "Name -eq '$group'")) {
        if ($PSCmdlet.ShouldProcess($group, 'Create group')) {
            New-ADGroup -Name $group -GroupScope Global -GroupCategory Security -Path $groupsOU -Description "All $dept staff"
            Write-Host "Created group $group"
        }
    }
}

$created = 0
$skipped = 0
foreach ($person in $staff) {
    $sam   = ($person.FirstName.Substring(0, 1) + $person.LastName).ToLower()
    $group = "GG-$($person.Department)"
    if (Get-ADUser -Filter "SamAccountName -eq '$sam'") {
        Write-Host "Skipped $sam (already exists)"
        $skipped++
    }
    elseif ($PSCmdlet.ShouldProcess($sam, "Create user in $($person.Department)")) {
        $user = @{
            Name                  = "$($person.FirstName) $($person.LastName)"
            DisplayName           = "$($person.FirstName) $($person.LastName)"
            GivenName             = $person.FirstName
            Surname               = $person.LastName
            SamAccountName        = $sam
            UserPrincipalName     = "$sam@$UpnSuffix"
            Department            = $person.Department
            Title                 = $person.Title
            Company               = 'Fry Lab Inc.'
            Path                  = "OU=$($person.Department),OU=Staff,$root"
            AccountPassword       = New-RandomPassword
            ChangePasswordAtLogon = $true
            Enabled               = $true
        }
        New-ADUser @user
        Write-Host "Created $sam"
        $created++
    }
    if ($PSCmdlet.ShouldProcess($group, "Add $sam")) {
        Add-ADGroupMember -Identity $group -Members $sam   # no error if already a member
    }
}
Write-Host "Done. Created: $created. Skipped: $skipped."
