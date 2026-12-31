# SOP-005: Create the OU structure, staff accounts and admin accounts

| Field | Value |
|---|---|
| Used when | Building the Fry Lab Inc. directory, or adding staff in bulk |
| Time needed | About 45 minutes |
| Permissions needed | Domain administrator on `dc01`, Administrator on the Hyper-V host |
| Last tested | 2026-12-30 |

## Background (read first)
- **Organizational unit (OU):** a folder in Active Directory. It decides which Group Policy applies to an account and who may manage it.
- **Group:** decides what an account can access. Being in the HR OU does **not** put someone in the HR group. Each person needs both.
- **`GG-`** means global group, which holds people. Permissions go to groups, never to individuals.
- **SamAccountName** is the short login (`jsmith`, used as `FRYLAB\jsmith`). **UserPrincipalName (UPN)** is the email-style login (`jsmith@frylab.internal`).
- Admins have two accounts: a daily one, and `adm-<name>` for admin tasks only. The built-in `Administrator` is for emergencies.

**Network impact:** none.

## Before you start
- [ ] SOP-003 completed and `dc01` healthy.
- [ ] `scripts/data/staff.csv` is correct. Usernames are first initial plus last name and must be unique.

## Steps
Run in PowerShell (Admin) on `dc01` unless a step says otherwise.

### 1. Create the OUs
```powershell
$base = "DC=corp,DC=frylab,DC=internal"
$root = "OU=FryLab,$base"
New-ADOrganizationalUnit -Name "FryLab" -Path $base
"Staff","Admins","Groups","Workstations","Servers","ServiceAccounts" | ForEach-Object { New-ADOrganizationalUnit -Name $_ -Path $root }
"Leadership","IT","Finance","HR","Sales","Operations" | ForEach-Object { New-ADOrganizationalUnit -Name $_ -Path "OU=Staff,$root" }
Get-ADOrganizationalUnit -Filter * -SearchBase $root | Select-Object -ExpandProperty DistinguishedName
```
Expect 13 OUs.

### 2. Add the short sign-in name
```powershell
Set-ADForest -Identity "corp.frylab.internal" -UPNSuffixes @{Add="frylab.internal"}
(Get-ADForest).UPNSuffixes
```
Without this, sign-in names end in the full `@corp.frylab.internal`. A real company normally uses its email domain here.

### 3. Copy the script and staff list into dc01
On the **Hyper-V host**, PowerShell (Admin), from the repo folder:
```powershell
Enable-VMIntegrationService -VMName "dc01" -Name "Guest Service Interface"
Copy-VMFile "dc01" -SourcePath ".\scripts\New-FryLabStaff.ps1" -DestinationPath "C:\Scripts\New-FryLabStaff.ps1" -CreateFullPath -FileSource Host
Copy-VMFile "dc01" -SourcePath ".\scripts\data\staff.csv" -DestinationPath "C:\Scripts\staff.csv" -CreateFullPath -FileSource Host
```
Add `-Force` to replace files copied earlier.

### 4. Rehearse, then create the staff
```powershell
cd C:\Scripts
.\New-FryLabStaff.ps1 -CsvPath .\staff.csv -WhatIf
.\New-FryLabStaff.ps1 -CsvPath .\staff.csv
```
Read the `-WhatIf` output before running the second line. The script creates the department groups, the accounts and the memberships, and skips anything that already exists.

Each account gets a random password that is never shown. When a person starts, reset the password for them in Active Directory Users and Computers and leave "must change password at next logon" ticked.

### 5. Create an admin account
Run the first line alone and type the password by hand. Use 15 or more characters.
```powershell
$pw = Read-Host "Admin password" -AsSecureString
```
```powershell
New-ADUser -Name "adm-jsmith" -DisplayName "Jane Smith (Admin)" -SamAccountName "adm-jsmith" -UserPrincipalName "adm-jsmith@frylab.internal" -Path "OU=Admins,OU=FryLab,DC=corp,DC=frylab,DC=internal" -AccountPassword $pw -Enabled $true
Add-ADGroupMember "Domain Admins" -Members "adm-jsmith"
```
Sign out and test the new login before relying on it. Admin accounts other than the built-in one must open PowerShell with **Run as administrator**.

### Adding one person by hand
1. Active Directory Users and Computers > FryLab > Staff > the department OU > New > User.
2. Choose the `@frylab.internal` ending.
3. Properties > **Organization**: fill in Job Title, Department and Company.
4. Properties > **Member Of** > Add > type `GG-` and click **Check Names** to choose the department group. Do not skip this step.

## Verify
```powershell
Get-ADUser -Filter * -SearchBase "OU=FryLab,DC=corp,DC=frylab,DC=internal" | Format-Table SamAccountName, UserPrincipalName
Get-ADGroup -Filter "Name -like 'GG-*'" | ForEach-Object { "$($_.Name): $(@(Get-ADGroupMember $_).Count)" }
```
Every sign-in name ends in `@frylab.internal`, and each group count matches the department.

## If it fails
| Symptom | Likely cause | Fix |
|---|---|---|
| "A positional parameter cannot be found that accepts argument ..." | A dash is missing before a setting name | Compare with the command above, or paste it through `Enter-PSSession -VMName dc01` |
| Script stops with "Cannot find an object" for an OU | Step 1 is incomplete, or a department is misspelled in the CSV | Fix it and run the script again |
| "HR" is not found in the Select Groups box | The search matches the start of the name | Type `GG-` and click Check Names |
| Access denied from an `adm-` account | PowerShell is not elevated | Reopen it with Run as administrator |

## Related
`scripts/New-FryLabStaff.ps1`, `sops/SOP-006-set-group-policy-baseline.md`, `standards/naming-and-ip-plan.md`
