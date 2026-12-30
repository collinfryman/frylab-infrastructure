# SOP-006: Set the Group Policy baseline

| Field | Value |
|---|---|
| Used when | Setting company-wide password, lockout and screen lock rules |
| Time needed | About 15 minutes |
| Permissions needed | Domain administrator on `dc01` |
| Last tested | 2026-12-30 (password and lockout rules). The screen lock is configured but not yet tested on a PC. |

## Background (read first)
A **Group Policy Object (GPO)** is a set of rules that Windows applies automatically to users or computers.

- The domain's password and lockout rules belong in the **Default Domain Policy**. Keep other settings out of it.
- Every other rule gets its own GPO with one job, linked to the OU it should affect. If it causes trouble, it can be turned off alone.

**Network impact:** none.

## Steps

### 1. Password and lockout rules
Server Manager > Tools > **Group Policy Management** > Forest > Domains > `corp.frylab.internal` > right-click **Default Domain Policy** > **Edit**. Go to Computer Configuration > Policies > Windows Settings > Security Settings > **Account Policies**.

| Folder | Setting | Value |
|---|---|---|
| Password Policy | Enforce password history | 24 |
| Password Policy | Maximum password age | 365 days |
| Password Policy | Minimum password age | 1 day |
| Password Policy | Minimum password length | 14 |
| Password Policy | Must meet complexity requirements | Enabled |
| Account Lockout Policy | Account lockout threshold | 10 |
| Account Lockout Policy | Account lockout duration | 15 minutes |
| Account Lockout Policy | Reset account lockout counter after | 15 minutes |
| Account Lockout Policy | Allow Administrator account lockout | Enabled |

Why: length protects better than frequent changes, which push people toward predictable passwords. Lockout stops endless guessing but forgives honest typos. Existing passwords keep working until they are next changed.

### 2. Screen lock for workstations
1. In Group Policy Management, right-click **FryLab > Workstations** > **Create a GPO in this domain, and Link it here**. Name it `WS-ScreenLock`.
2. Right-click it > **Edit** > Computer Configuration > Policies > Windows Settings > Security Settings > Local Policies > **Security Options**.
3. Set **Interactive logon: Machine inactivity limit** to `900` seconds (15 minutes).

This applies only to computers whose account is in the Workstations OU. New PCs land in the default `Computers` container and must be moved.

## Verify
```powershell
gpupdate /force
Get-ADDefaultDomainPasswordPolicy
```
Expect MinPasswordLength 14, MaxPasswordAge 365 days, PasswordHistoryCount 24, LockoutThreshold 10, LockoutDuration and LockoutObservationWindow 15 minutes.

For the screen lock, on a domain-joined PC in the Workstations OU: run `gpresult /r /scope computer` (as administrator) and confirm `WS-ScreenLock` is listed, then leave the PC idle for 15 minutes.

## Rollback
- Screen lock: right-click the `WS-ScreenLock` link and untick **Link Enabled**.
- Password rules: the previous values were 42 days maximum age and 7 characters minimum length.

## Related
`changes/CHG-004-password-lockout-and-screen-lock-policy.md`, `sops/SOP-005-create-ous-staff-and-admin-accounts.md`
