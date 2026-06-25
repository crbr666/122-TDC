<#
.SYNOPSIS
Version test du script de rapport d'etat technique de la machine.

.DESCRIPTION
Cette version reprend exactement la meme logique et les memes verifications que
chavagnat_adrien_script.ps1, mais simule les actions sensibles (creation du dossier
et du fichier Rapport, ecriture des informations dans le rapport) par des messages
affiches a l'ecran, afin de pouvoir tester le script sans modifier le systeme de
fichiers de maniere repetee. Le fichier log, lui, est reellement genere : il
constitue la preuve que le script s'est correctement deroule.

.PARAMETER NomMachine
Nom choisi pour identifier la machine dans le rapport.

.PARAMETER NomRapport
Nom du fichier contenant les informations collectees.

.PARAMETER NomLog
Nom du fichier contenant les operations et les erreurs.

.EXAMPLE
.\chavagnat_adrien_test.ps1 -NomMachine "poste-01" -NomRapport "poste-01-rapport.txt" -NomLog "poste-01-log.txt"

.OUTPUTS
Fichier log (C:\log) contenant les operations effectuees et les erreurs rencontrees.
Aucun fichier rapport n'est reellement cree : les ecritures sont affichees a l'ecran
avec le prefixe [SIMULATION].

.AUTHOR
Chavagnat Adrien

.CREATED
25.06.2026

.NOTES
Dossier du fichier log : C:\log (reel)
Dossier du fichier rapport : C:\Rapport (simule, jamais cree par cette version)
#>

param(
    [string]$NomMachine,
    [string]$NomRapport,
    [string]$NomLog
)

function Get-Horodatage {
    return (Get-Date -Format "dd.MM.yyyy HH:mm:ss")
}

# 1. Validation des parametres obligatoires (aucune saisie interactive autorisee)
if ([string]::IsNullOrWhiteSpace($NomMachine) -or [string]::IsNullOrWhiteSpace($NomRapport) -or [string]::IsNullOrWhiteSpace($NomLog)) {
    Write-Host "Usage : .\chavagnat_adrien_test.ps1 -NomMachine <nom> -NomRapport <fichier> -NomLog <fichier>"
    exit 1
}

$DossierLog = "C:\log"
$DossierRapport = "C:\Rapport"
$LogFile = Join-Path $DossierLog $NomLog
$RapportFile = Join-Path $DossierRapport $NomRapport

# 2. Fichier log (reel : c'est la preuve du bon deroulement du test)
if (-not (Test-Path $LogFile)) {
    New-Item -ItemType File -Path $LogFile -Force | Out-Null
}

# 3. Dossier et fichier Rapport (simule)
if (-not (Test-Path $DossierRapport)) {
    Write-Host "[SIMULATION] Creation du dossier Rapport : $DossierRapport"
    "[$(Get-Horodatage)] Creation du dossier Rapport" >> $LogFile
    Write-Host "[SIMULATION] Creation du fichier Rapport : $RapportFile"
    "[$(Get-Horodatage)] Creation du fichier Rapport" >> $LogFile
}
else {
    if (Test-Path $RapportFile) {
        "[$(Get-Horodatage)] le fichier Rapport existe deja" >> $LogFile
        Write-Host "le fichier Rapport existe deja"
        exit 1
    }
    else {
        Write-Host "[SIMULATION] Creation du fichier Rapport : $RapportFile"
        "[$(Get-Horodatage)] Creation du fichier Rapport" >> $LogFile
    }
}

Write-Host "[SIMULATION] Ecriture dans le rapport : Rapport systeme local"

# 4. Nom affiche de la machine (valeur fournie en parametre, pas de recherche systeme)
"[$(Get-Horodatage)] nom affiche [OK]" >> $LogFile
Write-Host "[SIMULATION] Ecriture dans le rapport : Nom affiche de la machine : $NomMachine"

# 5. Nom reel de la machine
try {
    $ReelName = $env:COMPUTERNAME
    "[$(Get-Horodatage)] nom reel [OK]" >> $LogFile
    Write-Host "[SIMULATION] Ecriture dans le rapport : Nom reel de la machine : $ReelName"
}
catch {
    Write-Error "nom reel [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "nom reel [erreur]"
    Write-Host "[SIMULATION] Ecriture dans le rapport : Nom reel de la machine : "
}

# 6. Version du systeme
try {
    $OS = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).Caption
    "[$(Get-Horodatage)] OS [OK]" >> $LogFile
    Write-Host "[SIMULATION] Ecriture dans le rapport : Version du systeme : $OS"
}
catch {
    Write-Error "OS [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "OS [erreur]"
    Write-Host "[SIMULATION] Ecriture dans le rapport : Version du systeme : "
}

# 7. Adresse IP principale
try {
    $IPaddress = (Get-NetIPConfiguration -ErrorAction Stop | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1).IPv4Address.IPAddress
    if ([string]::IsNullOrWhiteSpace($IPaddress)) { throw "Aucune interface active avec passerelle par defaut" }
    "[$(Get-Horodatage)] Adresse IP [OK]" >> $LogFile
    Write-Host "[SIMULATION] Ecriture dans le rapport : Adresse IP principale : $IPaddress"
}
catch {
    Write-Error "Adresse IP [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Adresse IP [erreur]"
    Write-Host "[SIMULATION] Ecriture dans le rapport : Adresse IP principale : "
}

# 8. Espace disque disponible (ajoute lors de la realisation, voir rapport section 6)
try {
    $EspaceDisque = [math]::Round((Get-PSDrive -Name C -ErrorAction Stop).Free / 1GB, 2)
    "[$(Get-Horodatage)] Espace disque [OK]" >> $LogFile
    Write-Host "[SIMULATION] Ecriture dans le rapport : Espace disque disponible : $EspaceDisque GO"
}
catch {
    Write-Error "Espace disque [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Espace disque [erreur]"
    Write-Host "[SIMULATION] Ecriture dans le rapport : Espace disque disponible : "
}

# 9. Utilisateur connecte
try {
    $CurrentUser = $env:USERNAME
    "[$(Get-Horodatage)] Utilisateur [OK]" >> $LogFile
    Write-Host "[SIMULATION] Ecriture dans le rapport : Utilisateur connecte : $CurrentUser"
}
catch {
    Write-Error "Utilisateur [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Utilisateur [erreur]"
    Write-Host "[SIMULATION] Ecriture dans le rapport : Utilisateur connecte : "
}

# 10. Date et heure du rapport
$Date = Get-Horodatage
Write-Host "[SIMULATION] Ecriture dans le rapport : Date et heure du rapport : $Date"

# 11. Fin
Write-Host "fin du script"
exit 0
