# Read-only AGDLP RBAC & NTFS Compliance Audit for lab.IT125.internal
Write-Host "=== 1. DEPARTMENTAL OUs ===" -ForegroundColor Cyan
Get-ADOrganizationalUnit -Filter * | Where-Object { $_.Name -in @("Managers","Sales Users","Marketing Users") } |
    Select-Object Name, DistinguishedName | Format-Table -AutoSize

Write-Host "=== 2. AGDLP SECURITY GROUP HIERARCHY ===" -ForegroundColor Cyan
foreach ($g in @("GG_Managers","GG_Sales","GG_Marketing","DL_Share_Sales_Full","DL_Share_Marketing_Full")) {
    Write-Host "`nGroup: $g" -ForegroundColor Yellow
    Get-ADGroupMember -Identity $g | Select-Object Name, SamAccountName, ObjectClass | Format-Table -AutoSize
}

Write-Host "=== 3. SMB SHARE & EXPLICIT NTFS ACLs ===" -ForegroundColor Cyan
Get-SmbShareAccess -Name "Share_Files" | Format-Table -AutoSize
foreach ($path in @("C:\Share_Files\Sales","C:\Share\Marketing")) {
    $acl = Get-Acl -Path $path
    Write-Host "`nFolder: $path | Inheritance Disabled: $($acl.AreAccessRulesProtected)" -ForegroundColor Yellow
    $acl.Access | Select-Object IdentityReference, FileSystemRights, IsInherited | Format-Table -AutoSize
}