<#
.SYNOPSIS
    crée un rapport d'état technique de la machine
.DESCRIPTION
    le script collecte automatiquement les informations de la machine sur laquelle il est exécuté:
    - nom réel de la machine
    - version du système d'exploitation
    - Adresse IP utilisée par la machine
    - Espace disque disponible
    - utilisateur connecté
.PARAMETER NomMachine
    nom choisi pour identifier la machine dans le rapport
.PARAMETER NomRapport
    Nom du fichier contenant les informations collectées
.PARAMETER NomLog
    nom du fichier contenant les opérations et les erreurs
.EXAMPLE
    .\chavagnat_adrien_script.ps1 -NomMachine "poste-01" -NomRapport "poste-01-rapport.txt" -NomLog "poste-01-log.txt"
.OUTPUTS
    Fichier rapport (C:\Rapport) contenant les informations collectées.
    Fichier log (C:\log) contenant les opérations effectuées et les erreurs rencontrées.
.AUTHOR
    Chavagnat Adrien
.CREATED
    15.05.2026
.NOTES
    Dossier du fichier log : C:\log
    Dossier du fichier rapport : C:\Rapport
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
    Write-Host "Usage : .\chavagnat_adrien_script.ps1 -NomMachine <nom> -NomRapport <fichier> -NomLog <fichier>"
    exit 1
}

$DossierLog = "C:\log"
$DossierRapport = "C:\Rapport"
$LogFile = Join-Path $DossierLog $NomLog
$RapportFile = Join-Path $DossierRapport $NomRapport

# 2. Fichier log
if (-not (Test-Path $LogFile)) {
    New-Item -ItemType File -Path $LogFile -Force | Out-Null
}

# 3. Dossier et fichier Rapport
if (-not (Test-Path $DossierRapport)) {
    New-Item -ItemType Directory -Path $DossierRapport -Force | Out-Null
    "[$(Get-Horodatage)] Creation du dossier Rapport" >> $LogFile
    New-Item -ItemType File -Path $RapportFile -Force | Out-Null
    "[$(Get-Horodatage)] Creation du fichier Rapport" >> $LogFile
}
else {
    if (Test-Path $RapportFile) {
        "[$(Get-Horodatage)] le fichier Rapport existe deja" >> $LogFile
        Write-Host "le fichier Rapport existe deja"
        exit 1
    }
    else {
        New-Item -ItemType File -Path $RapportFile -Force | Out-Null
        "[$(Get-Horodatage)] Creation du fichier Rapport" >> $LogFile
    }
}

"Rapport systeme local" >> $RapportFile
"" >> $RapportFile

# 4. Nom affiche de la machine (valeur fournie en parametre, pas de recherche systeme)
"[$(Get-Horodatage)] nom affiche [OK]" >> $LogFile
"Nom affiche de la machine : $NomMachine" >> $RapportFile

# 5. Nom reel de la machine
try {
    $ReelName = $env:COMPUTERNAME
    "[$(Get-Horodatage)] nom reel [OK]" >> $LogFile
    "Nom reel de la machine : $ReelName" >> $RapportFile
}
catch {
    Write-Error "nom reel [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "nom reel [erreur]"
    "Nom reel de la machine : " >> $RapportFile
}

# 6. Version du systeme
try {
    $OS = (Get-CimInstance -ClassName Win32_OperatingSystem -ErrorAction Stop).Caption
    "[$(Get-Horodatage)] OS [OK]" >> $LogFile
    "Version du systeme : $OS" >> $RapportFile
}
catch {
    Write-Error "OS [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "OS [erreur]"
    "Version du systeme : " >> $RapportFile
}

# 7. Adresse IP principale
try {
    $IPaddress = (Get-NetIPConfiguration -ErrorAction Stop | Where-Object { $_.IPv4DefaultGateway } | Select-Object -First 1).IPv4Address.IPAddress
    if ([string]::IsNullOrWhiteSpace($IPaddress)) { throw "Aucune interface active avec passerelle par defaut" }
    "[$(Get-Horodatage)] Adresse IP [OK]" >> $LogFile
    "Adresse IP principale : $IPaddress" >> $RapportFile
}
catch {
    Write-Error "Adresse IP [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Adresse IP [erreur]"
    "Adresse IP principale : " >> $RapportFile
}

# 8. Espace disque disponible (ajoute lors de la realisation, voir rapport section 6)
try {
    $EspaceDisque = [math]::Round((Get-PSDrive -Name C -ErrorAction Stop).Free / 1GB, 2)
    "[$(Get-Horodatage)] Espace disque [OK]" >> $LogFile
    "Espace disque disponible : $EspaceDisque GO" >> $RapportFile
}
catch {
    Write-Error "Espace disque [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Espace disque [erreur]"
    "Espace disque disponible : " >> $RapportFile
}

# 9. Utilisateur connecte
try {
    $CurrentUser = $env:USERNAME
    "[$(Get-Horodatage)] Utilisateur [OK]" >> $LogFile
    "Utilisateur connecte : $CurrentUser" >> $RapportFile
}
catch {
    Write-Error "Utilisateur [erreur] : $($_.Exception.Message)" 2>> $LogFile
    Write-Host "Utilisateur [erreur]"
    "Utilisateur connecte : " >> $RapportFile
}

# 10. Date et heure du rapport
$Date = Get-Horodatage
"Date et heure du rapport : $Date" >> $RapportFile

# 11. Fin
Write-Host "fin du script"
exit 0