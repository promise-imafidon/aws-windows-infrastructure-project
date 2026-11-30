<#
.SYNOPSIS
    Audits Active Directory Domain Controller health, DNS SRV records, Domain Admins RBAC, SMB shares, and GPOs.
.DESCRIPTION
    Read-only verification script for the AWS EC2 Windows Server 2022 Domain Controller (IT125.local).
#>

Write-Host "=== 1. ACTIVE DIRECTORY FOREST & DC HEALTH ===" -ForegroundColor Cyan
Get-ADDomain | Select-Object DNSRoot, NetBIOSName, DomainMode | Format-Table -AutoSize
Get-ADDomainController | Select-Object HostName, IPv4Address, Site, IsGlobalCatalog | Format-Table -AutoSize

Write-Host "=== 2. DNS SRV LOCATOR RECORDS (_msdcs.IT125.local) ===" -ForegroundColor Cyan
Resolve-DnsName -Name "_ldap._tcp.dc._msdcs.lab.IT125.internal" -Type SRV | Select-Object Name, NameTarget, Port | Format-Table -AutoSize

Write-Host "=== 3. DELEGATED DOMAIN ADMINS MEMBERSHIP ===" -ForegroundColor Cyan
Get-ADGroupMember -Identity "Domain Admins" | Select-Object Name, SamAccountName, ObjectClass | Format-Table -AutoSize

Write-Host "=== 4. SMB POLICY SHARE & GROUP POLICY OBJECTS ===" -ForegroundColor Cyan
Get-SmbShare -Name "Wallpaper" | Select-Object Name, Path, Description | Format-Table -AutoSize
Get-GPO -All | Select-Object DisplayName, GpoStatus, CreationTime | Format-Table -AutoSize