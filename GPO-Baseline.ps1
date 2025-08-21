# Requires: GroupPolicy module
# Run as a Domain Admin on a Domain Controller or with RSAT tools installed

# Set GPO Name
$gpoName = "Standard Security Baselines"

# Import the required module
Import-Module GroupPolicy

# Check if GPO already exists
$existingGPO = Get-GPO -Name $gpoName -ErrorAction SilentlyContinue
if ($existingGPO) {
    Write-Host "GPO '$gpoName' already exists. Exiting..." -ForegroundColor Yellow
    return
}

# Create new GPO
$newGPO = New-GPO -Name $gpoName
Write-Host "GPO '$gpoName' created successfully." -ForegroundColor Green

# Set password policy settings using secedit-compatible inf template
$infTemplate = @"
[System Access]
MinimumPasswordAge = 1
MaximumPasswordAge = 90
MinimumPasswordLength = 14
PasswordComplexity = 1
PasswordHistorySize = 24
LockoutBadCount = 10
ResetLockoutCount = 15
LockoutDuration = 15
"@

# Save the .inf file temporarily
$infPath = "$env:TEMP\PasswordPolicy.inf"
$infTemplate | Out-File -FilePath $infPath -Encoding ASCII

# Create a security template with LGPO.exe or via Import-GPO or Set-GPRegistryValue + GPO settings
# Here we use secedit for demonstration and export/import via GPO

# Apply the template to the GPO (need to backup to template folder first)
$gpoBackupPath = "$env:TEMP\GPOBackup"
Backup-GPO -Name $gpoName -Path $gpoBackupPath -ErrorAction Stop

# Find the GPO ID folder
$gpoGUID = ($newGPO.Id).Guid
$policyPath = Join-Path -Path $gpoBackupPath -ChildPath $gpoGUID

# Overwrite the GptTmpl.inf in the backup with our new settings
$gpttmplPath = Join-Path -Path $policyPath -ChildPath "DomainSysvol\GPO\Machine\Microsoft\Windows NT\SecEdit\GptTmpl.inf"
if (-not (Test-Path -Path (Split-Path -Path $gpttmplPath))) {
    New-Item -Path (Split-Path -Path $gpttmplPath) -ItemType Directory -Force
}
$infTemplate | Out-File -FilePath $gpttmplPath -Encoding ASCII

# Import the modified backup to update GPO
Import-GPO -BackupGpoName $gpoName -Path $gpoBackupPath -TargetName $gpoName -CreateIfNeeded

Write-Host "Password policy settings applied to '$gpoName' GPO." -ForegroundColor Cyan

# Clean up temporary files
Remove-Item $infPath -Force
Remove-Item $gpoBackupPath -Recurse -Force

Write-Host "Done! GPO created with security baseline. Not linked yet." -ForegroundColor Green


