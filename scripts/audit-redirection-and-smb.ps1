<#
.SYNOPSIS
    Audits dedicated D: volume, GPO Folder Redirection status, root NTFS ACLs, and active Linux SMB sessions.
.DESCRIPTION
    Read-only compliance verification script for Module 06 (lab.IT125.internal).
#>

Write-Host "=== 1. DEDICATED DATA VOLUME (D:) & HIDDEN SMB SHARE (UserData$) ===" -ForegroundColor Cyan
Get-Volume -DriveLetter D | Select-Object DriveLetter, FileSystemLabel, FileSystem, SizeRemaining, Size | Format-Table -AutoSize
Get-SmbShareAccess -Name "UserData$" | Format-Table -AutoSize

Write-Host "=== 2. FOLDER REDIRECTION GPO STATUS ===" -ForegroundColor Cyan
Get-GPO -Name "GPO_User_Folder_Redirection" | Select-Object DisplayName, GpoStatus, CreationTime, ModificationTime | Format-Table -AutoSize

Write-Host "=== 3. MICROSOFT-HARDENED ROOT NTFS ACLs (D:\Shares\UserData) ===" -ForegroundColor Cyan
$Acl = Get-Acl -Path "D:\Shares\UserData"
Write-Host "Inheritance Blocked: $($Acl.AreAccessRulesProtected)" -ForegroundColor Yellow
$Acl.Access | Select-Object IdentityReference, FileSystemRights, AccessControlType, InheritanceFlags, PropagationFlags | Format-Table -AutoSize

Write-Host "=== 4. ACTIVE CROSS-PLATFORM SMB SESSIONS (LINUX -> WINDOWS SERVER) ===" -ForegroundColor Cyan
Get-SmbSession | Select-Object ClientComputerName, ClientUserName, Dialect, NumOpens | Format-Table -AutoSize