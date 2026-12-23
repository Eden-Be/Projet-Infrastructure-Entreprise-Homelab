<#
.SYNOPSIS
    Création en masse d'utilisateurs Active Directory à partir d'un fichier CSV.

.DESCRIPTION
    Pour chaque ligne du CSV (Prenom;Nom;Service) :
      - génère un identifiant (1re lettre du prénom + nom, sans accents) et ajoute un suffixe numérique en cas de doublon ;
      - crée l'OU du service et le groupe GG_<Service> s'ils n'existent pas ;
      - crée le compte avec changement de mot de passe obligatoire à la première connexion ;
      - ajoute l'utilisateur à son groupe ;
      - journalise chaque action dans C:\Scripts\creation_<date>.log.

.PARAMETER CsvPath
    Chemin du CSV (séparateur ";", encodage UTF-8, colonnes Prenom;Nom;Service).

.PARAMETER Simulation
    Affiche ce qui serait fait sans rien créer (-WhatIf).

.PARAMETER DefaultPassword
    Mot de passe initial (SecureString). S'il est omis, il est demandé au lancement.

.EXAMPLE
    .\Creer-Utilisateurs.ps1 -Simulation
    .\Creer-Utilisateurs.ps1
#>
param(
    [string]$CsvPath = "C:\Scripts\utilisateurs.csv",
    [switch]$Simulation,
    [SecureString]$DefaultPassword
)

# Aucun mot de passe en dur dans le script : il est saisi à l'exécution.
if (-not $DefaultPassword) {
    $DefaultPassword = Read-Host "Mot de passe initial des nouveaux comptes" -AsSecureString
}

# Noms de domaine et chemins déduits de l'AD (adapter "Entreprise" si l'OU racine est différente)
$DomainInfo = Get-ADDomain
$Domain     = $DomainInfo.DNSRoot
$BaseDN     = "OU=Utilisateurs,OU=Entreprise,$($DomainInfo.DistinguishedName)"
$GroupsDN   = "OU=Groupes,OU=Entreprise,$($DomainInfo.DistinguishedName)"
$Log        = "C:\Scripts\creation_$(Get-Date -Format yyyyMMdd_HHmm).log"
$Prefixe    = if ($Simulation) { "[SIMULATION] " } else { "" }

function Remove-Accents([string]$s) {
    $s.Normalize([Text.NormalizationForm]::FormD) -replace '\p{Mn}', ''
}
function Write-Log([string]$msg) {
    $line = "$(Get-Date -Format 'HH:mm:ss') $Prefixe$msg"
    Write-Host $line
    Add-Content -Path $Log -Value $line -Encoding UTF8
}

Import-Csv -Path $CsvPath -Delimiter ";" -Encoding UTF8 | ForEach-Object {
    $prenom  = $_.Prenom.Trim()
    $nom     = $_.Nom.Trim()
    $service = (Remove-Accents $_.Service.Trim()) -replace '[^A-Za-z0-9]', ''

    # Identifiant : première lettre du prénom + nom, sans accents ni espaces
    $racine = ((Remove-Accents ($prenom.Substring(0,1) + $nom)).ToLower()) -replace '[^a-z0-9]', ''
    if ($racine.Length -gt 18) { $racine = $racine.Substring(0,18) }
    $login = $racine
    $i = 1
    while (Get-ADUser -Filter "SamAccountName -eq '$login'") { $i++; $login = "$racine$i" }

    try {
        # OU du service (créée si absente)
        $ouDN = "OU=$service,$BaseDN"
        if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$ouDN'")) {
            New-ADOrganizationalUnit -Name $service -Path $BaseDN -WhatIf:$Simulation
            Write-Log "OU créée : $service"
        }
        # Groupe du service (créé si absent)
        $grp = "GG_$service"
        if (-not (Get-ADGroup -Filter "Name -eq '$grp'")) {
            New-ADGroup -Name $grp -GroupScope Global -GroupCategory Security -Path $GroupsDN -WhatIf:$Simulation
            Write-Log "Groupe créé : $grp"
        }

        New-ADUser -Name "$prenom $nom ($login)" `
            -GivenName $prenom -Surname $nom `
            -DisplayName "$prenom $nom" `
            -SamAccountName $login `
            -UserPrincipalName "$login@$Domain" `
            -Department $service `
            -Path $ouDN `
            -AccountPassword $DefaultPassword `
            -ChangePasswordAtLogon $true `
            -Enabled $true -WhatIf:$Simulation

        if (-not $Simulation) { Add-ADGroupMember -Identity $grp -Members $login }
        Write-Log "OK : $prenom $nom -> $login ($service)"
    }
    catch {
        Write-Log "ERREUR : $prenom $nom -> $($_.Exception.Message)"
    }
}
