<#
.SYNOPSIS
    Audit hebdomadaire de l'Active Directory : 3 rapports CSV dans C:\Scripts\audit.

.DESCRIPTION
    1. Comptes actifs inutilisés depuis 90 jours
    2. Comptes dont le mot de passe n'expire jamais
    3. Membres du groupe Admins du domaine (retrouvé par son SID, quelle que soit la langue du serveur)
#>
$Dossier = "C:\Scripts\audit"
New-Item -ItemType Directory -Path $Dossier -Force | Out-Null
$Date = Get-Date -Format yyyyMMdd

# 1. Comptes actifs inutilisés depuis 90 jours
Search-ADAccount -AccountInactive -TimeSpan 90.00:00:00 -UsersOnly |
  Where-Object Enabled |
  Select-Object Name,SamAccountName,LastLogonDate |
  Export-Csv "$Dossier\inactifs_$Date.csv" -NoTypeInformation -Delimiter ";" -Encoding UTF8

# 2. Mots de passe qui n'expirent jamais
Get-ADUser -Filter 'PasswordNeverExpires -eq $true' -Properties PasswordNeverExpires |
  Select-Object Name,SamAccountName |
  Export-Csv "$Dossier\mdp_sans_expiration_$Date.csv" -NoTypeInformation -Delimiter ";" -Encoding UTF8

# 3. Membres des Admins du domaine (RID 512)
$SidAdmins = (Get-ADDomain).DomainSID.Value + "-512"
Get-ADGroupMember -Identity $SidAdmins |
  Select-Object Name,SamAccountName |
  Export-Csv "$Dossier\admins_domaine_$Date.csv" -NoTypeInformation -Delimiter ";" -Encoding UTF8

Write-Host "Audit terminé : $Dossier"
