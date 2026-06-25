0.1. **Page de Garde**
---
Auteur : Chavagnat Adrien </br>
Date : 25.06.2026 </br>
Module : 122 - Automatiser des procédures à l’aide de scripts </br>

---
# 1. Table des matières
- [1. Table des matières](#1-table-des-matières)
- [2. Introduction](#2-introduction)
- [3. Informer](#3-informer)
  - [3.1. Cahier des charges](#31-cahier-des-charges)
  - [3.2. Analyse du besoin](#32-analyse-du-besoin)
  - [3.3. Commandes utilisées](#33-commandes-utilisées)
- [4. Planifier](#4-planifier)
  - [4.1. Description No Code](#41-description-no-code)
- [5. Décider](#5-décider)
  - [5.1. Éléments à produire](#51-éléments-à-produire)
  - [5.2. Choix techniques](#52-choix-techniques)
- [6. Réaliser](#6-réaliser)
  - [6.1. Diagramme de flux](#61-diagramme-de-flux)
  - [6.2. Script](#62-script)
  - [6.3. Journalisation](#63-journalisation)
- [7. Contrôler](#7-contrôler)
  - [7.1. Cas de tests](#71-cas-de-tests)
- [8. Évaluer](#8-évaluer)
- [9. Conclusion](#9-conclusion)

---

# 2. Introduction

Ce document présente la réalisation d'un script Powershell selon la méthode des six étapes de travail : 
- S'Informer
- Planifier
- Décider
- Réaliser
- Contrôler
- Évaluer.

Le script a pour objectif de disposer rapidement d'un état technique de chaque machine afin de faciliter les opérations de maintenance et de diagnostique. Il permet d'automatiser la recherche d'infromations à collecter comme:
- le nom de la machine
- son os et sa version
- son adresse IP
- son espace disque
- l'utilisateur connecté

il permettra ainsi d'assurer d'éviter la recherche manuelle, qui est une tache répétitive et lente, et de réduire les sources d'erreur et la difficulté de documentation.

Ce rapport détaille les réflexions, les choix techniques et les résultats obtenus à chaque étape du développement.

# 3. Informer

En tant qu'administrateur système dans une entreprise qui possède plusieurs postes linux et windows, le responsable informatique souhaite disposer rapidement d'un état technique de chaque machine. Actuellement, chaque administrateur collecte ces informations en exécutant différentes commandes système.

## 3.1. Cahier des charges

L responsable demande de dévelloper un script permettant d'automatiser la collecte d'informations systèmes **sur la machine sur laquelle le script est exécuté**

le script doit entièrement être automatisé et aucune saisie utilisateur ne doit être demandée pendant son exécution.

Toutes les informations nécessaires doivent être transmises sous forme de paramètres:
- nom affiché de la machine
    Nom choisi pour identifier la machine dans le rapport
- nom du fichier rapport
    nom du fichier contenant les informations collectées
- nom du fichier log
    nom du fichier contenant les opérations et les erreurs.

Les informations à collecter sont :

| information à collecter   | description                                       |
| :------------------------ | ------------------------------------------------- |
| nom affiché de la machine | valeur donnée en paramètre                        |
| nom réel de la machine    | nom retourné par le système                       |
| Version du système        | version ou distribution du système d'exploitation |
| Adresse IP principale     | Adresse IP utilisée par la machine                |
| Espace disque disponible  | espace libre sur le disque principale             |
| utilisateur connecté      | utilisateur actuellement connecté                 |
| date et heure             | date et heure de génération du rapport            |

Le fichier rapport est attendu sous forme de fichier texte. Exemple attendu du contenu :

```
Rapport système local

Nom affiché de la machine : poste-01
Nom réel de la machine : F105-LAPTOP02
Version du système: Windows 11 Pro
Adresse IP principale : 192.168.1.25
Espace disque disponible : 120 GO
Utilisateur connecté : utilisateur1
Date et heure du rapport : 15.01.2026 14:30
```
## 3.2. Analyse du besoin

L'analyse du cahier des charges (§3.1) fait apparaître les besoins suivants :
- Le script doit s'exécuter de façon totalement autonome : aucune saisie interactive ne doit être déclenchée, même en cas de paramètre manquant. Cela exclut l'utilisation de `[Parameter(Mandatory)]`, qui provoquerait une invite PowerShell, et impose une validation manuelle suivie d'un arrêt du script.
- Les informations à collecter ont deux origines différentes : le nom affiché est une simple valeur transmise en paramètre, alors que le nom réel, l'OS, l'adresse IP, l'espace disque et l'utilisateur connecté nécessitent une recherche système qui peut échouer. Ces deux cas doivent être traités différemment dans le script.
- Le script doit pouvoir être relancé sans écraser un rapport existant : il faut donc vérifier l'existence du fichier rapport avant toute écriture, et arrêter le script si un rapport du même nom existe déjà.
- Le script doit produire le même résultat sur n'importe quel poste Windows du parc, sans modification du code.
- Chaque opération et chaque erreur doivent être journalisées avec horodatage, pour permettre un suivi a posteriori sans avoir à relancer le script.

## 3.3. Commandes utilisées

Afin de réaliser ce script, les éléments suivants ont été recherchés et documentés :
- Documentation officielle Microsoft Learn (`Get-Help -Online`) pour les cmdlets CIM et réseau
- Aide intégrée PowerShell (`Get-Help <cmdlet> -Examples`)
- Scripts précédents du cours (`RapportSysteme.ps1`, `nettoyage.ps1`) pour les patterns de vérification d'existence et de journalisation

voici les commandes importantes utilisées :
| commandes | Description |
| :-------- | ----------- |
| `Join-Path` | Construit le chemin complet d'un fichier à partir d'un dossier et d'un nom de fichier |
| `Test-Path` | Vérifie l'existence d'un fichier ou d'un dossier avant d'agir |
| `New-Item` | Crée un fichier ou un dossier (log, dossier Rapport, fichier Rapport) |
| `Get-CimInstance` (Win32_OperatingSystem) | Récupère la version du système d'exploitation |
| `Get-NetIPConfiguration` | Récupère la configuration IP de l'interface possédant une passerelle par défaut, pour éviter une adresse APIPA |
| `Get-PSDrive` | Récupère l'espace disque libre du disque C: |
| `$env:COMPUTERNAME` / `$env:USERNAME` | Variables d'environnement donnant le nom réel de la machine et l'utilisateur connecté |
| `Write-Error` + `2>>` | Écrit un message d'erreur sur le flux d'erreur, redirigé et ajouté dans le fichier log |
| `Write-Host` | Affiche un message en console |
| `try` / `catch` | Encadre chaque recherche système pour gérer un échec sans interrompre le script |
| `[string]::IsNullOrWhiteSpace` | Valide qu'un paramètre obligatoire a bien été fourni |

# 4. Planifier

## 4.1. Description No Code

1. l'utilisateur rentre les paramètres suivant:
- nom de la machine
- nom du fichier `rapport`
- nom du fichier `log`
    Si l'un des paramètres manque :
      il affiche un message d'utilisation du script

2. le script parcourt les fichiers le dossier `C:\log` à la recherche du fichier `log`
    S'il n'existe pas :
      il crée le fichier `log`

3. il parcourt le disque C: à la recherche du dossier Rapport.
    s'il n'existe pas :
      il crée le dossier Rapport
      il inscrit "Creation du dossier Rapport" + date et heure dans le fichier `log`
      il crée le fichier `Rapport`
      il inscrit `Creation du fichier Rapport` + date et heure dans le fichier `log`
    
    s'il existe :
      il parcourt les fichiers rapports
        Si le fichier `Rapport` existe :
          Il inscrit dans le fichier `log` "le fichier Rapport existe déjà"
          il affiche "le fichier Rapport existe déjà" en console
          il arrête le script
        S'il n'existe pas :
          il crée le fichier `Rapport`
          il inscrit dans le fichier log "Creation du fichier Rapport" + date et heure

4. Il inscrit "Rapport système local" dans le fichier `Rapport`

5. Il cherche le nom affiché de la machine et l'inscrit dans la variable `DisplayName`
    S'il le trouve:
      Il inscrit `nom affiché [OK]` dans le fichier `log`
      Il inscrit "nom affiché de la machine : " + `DisplayName` dans le fichier `Rapport`
    S'il ne le trouve pas:
      il inscrit `Nom affiché [erreur]` + message système de l'erreur dans le fichier `log`
      il affiche `nom affiché [erreur]` dans la console
      il inscrit `nom affiché de la machine : ` dans le `Rapport`

6. il cherche le nom de la machine réel et l'inscrit dans la variable `ReelName`
    S'il le trouve :
      il inscrit "nom reel [ok]" dans le fichier `log`
      il inscrit "nom réel de la machine : " + `ReelName`
    Sinon :
      il inscrit "nom reel [erreur]" dans le fichier `log` + le message système d'erreur
      Il affiche "nom reel [erreur]" dans la console
      il inscrit "nom réel de la machine :" dans le `Rapport`

7. il cherche la version de l'OS dans le système et l'inscrit dans la variable OS
    S'il le trouve :
      il inscrit "OS [ok]" dans le fichier `log`
      il inscrit "version du système : " + la variable OS
    sinon :
      inscription "OS [erreur]" dans le fichier `log` + message d'erreur système
      affiche "OS [erreur]" dans la console
      inscription "version du système : " dans le fichier `Rapport`

8. il cherche l'adresse IP de la machine et l'attribut à la variable IPaddress
    S'il le trouve :
      inscription "Adresse IP [ok]" dans le fichier `log`
      inscription "Adresse IP principale : " + variable IPaddress
    Sinon:
      inscription "adresse IP [erreur]" + message d'erreur système dans le fichier `log`
      affichage "Adresse IP [erreur]" dans la console
      inscription "Adresse IP principale : " dans le fichier `Rapport`

9. Il cherche l'utilisateur connecté et l'attribut à la variable CurrentUser
    S'il le trouve:
      inscription "Utilisateur [ok]" dans le fichier `log`
      inscription "Utilisateur connecté : " + CurrentUser dans le fichier `Rapport`
    Sinon:
      Inscription "utilisateur [erreur]" dans le fichier log + message d'erreur système
      Affichage "utilisateur [erreur]" dans la console
      inscription "Utilisateur connecté : " dans le fichier `Rapport`

10. Il inscrit la date et l'heure dans la variable Date
    Il inscrit "Date et heure du rapport : " + la variable date dans le fichier `Rapport`

11. il affiche "fin du script" et termine.

# 5. Décider

## 5.1. Éléments à produire

les éléments demandés pour contrôle sont les suivants:
- Rapport complet `chavagnat_adrien_rapport.md`
- script final `chavagnat_adrien_script.ps1`
- script de test `chavagnat_adrien_test.ps1`
- Fichier de log `chavagnat_adrien_log.txt`
- Diagramme de flux `chavagnat_adrien_diagramme.drawio`

## 5.2. Choix techniques

- **Validation manuelle des paramètres** (`[string]::IsNullOrWhiteSpace` + `exit`) plutôt que `[Parameter(Mandatory)]` : un paramètre obligatoire manquant déclencherait normalement une invite interactive PowerShell, ce qui est explicitement interdit par le cahier des charges.
- **Chemins `C:\log` et `C:\Rapport` laissés en dur** dans le script : le cahier des charges ne fournit que 3 paramètres (nom de machine, nom du fichier rapport, nom du fichier log) et l'algorithme (§4.1) fixe lui-même ces deux emplacements. Décision prise en connaissance du compromis sur le critère 4 (intégration système).
- **Nom affiché de la machine assigné directement depuis le paramètre** `$NomMachine`, sans recherche système, conformément au tableau du cahier des charges (§3.1) qui précise que cette valeur est « donnée en paramètre ».
- **Sélection de l'adresse IP via `Get-NetIPConfiguration`** filtrée sur la présence d'une passerelle par défaut, plutôt que la première adresse IPv4 trouvée : un premier essai avec une simple liste d'adresses IPv4 retournait une adresse APIPA (`169.254.x.x`) d'un adaptateur inactif (Bluetooth) ; ce bug a été identifié et corrigé pendant les tests (voir §7.1).
- **`Write-Error` combiné à la redirection `2>>`** pour les erreurs, seule manière d'utiliser réellement le flux d'erreur de PowerShell, avec un message console séparé (`Write-Host`) pour respecter l'algorithme qui distingue le contenu détaillé du log de celui, plus court, affiché en console.
- **Espace disque disponible inséré entre l'adresse IP et l'utilisateur connecté**, à la position où il apparaît dans le tableau du cahier des charges (§3.1), bien qu'absent de l'algorithme initial (voir §6).

# 6. Réaliser

Lors de la planification [4.1. Description No Code](#41-description-no-code), la récupération de l'espace disque disponible n'a pas été anticipée dans l'algorithme. Cette omission n'a été identifiée qu'au moment de la réalisation : la collecte de cette information a donc été ajoutée directement dans le script final, sans modifier rétroactivement le diagramme ni la description No Code, afin de conserver la traçabilité fidèle du travail de planification initial.

## 6.1. Diagramme de flux

Le diagramme de flux ([chavagnat_adrien_diagramme.drawio](chavagnat_adrien_diagramme.drawio)) représente graphiquement la version No Code décrite en §4.1, avec les symboles standards (terminateurs, blocs de traitement, losanges de décision, parallélogrammes d'entrée/sortie). Le script ci-dessous suit exactement le même ordre et la même logique que ce diagramme, à l'exception de l'ajout de l'espace disque mentionné ci-dessus.

## 6.2. Script

Le script final (`chavagnat_adrien_script.ps1`) reprend fidèlement les 11 étapes de l'algorithme (§4.1), avec l'ajout de la collecte de l'espace disque disponible (voir l'explication ci-dessus). Il valide ses paramètres en tout début d'exécution, vérifie systématiquement l'existence des dossiers et fichiers avant toute création, et encadre chaque recherche système d'un bloc `try`/`catch`.

```powershell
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
```

## 6.3. Journalisation

Chaque opération est journalisée dans le fichier log avec un horodatage (`dd.MM.yyyy HH:mm:ss`). Les messages de succès sont ajoutés avec l'opérateur `>>`, qui écrit sur le flux de sortie standard. Les messages d'erreur utilisent `Write-Error` associé à la redirection `2>>`, qui écrit réellement sur le flux d'erreur (flux 2) de PowerShell — c'est la seule manière d'utiliser ce flux de façon authentique, plutôt qu'une simple chaîne de texte redirigée artificiellement ; un message court et distinct est affiché en console via `Write-Host`, conformément à l'algorithme (§4.1) qui différencie le contenu détaillé du log de celui, plus court, affiché à l'écran.

Pour valider ce mécanisme de journalisation sans agir sur le système de fichiers à chaque test, une version test (`chavagnat_adrien_test.ps1`) reprend exactement la même logique, mais remplace les actions sensibles (création du dossier/fichier Rapport, écriture des informations collectées) par des messages `[SIMULATION]` affichés en console. Seul le fichier log reste réellement généré, car il constitue la preuve du bon déroulement du test.

```powershell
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

```
# 7. Contrôler

## 7.1. Cas de tests

| scénario | résultat attendu | résultat obtenu | Conformité |
| :------- | ---------------- | --------------- | ---------- |
| Exécution sans aucun paramètre | Affichage d'un message d'utilisation en console, arrêt du script (aucune saisie interactive demandée), code de sortie 1 | Message `Usage : .\chavagnat_adrien_script.ps1 -NomMachine <nom> -NomRapport <fichier> -NomLog <fichier>` affiché, script arrêté, code de sortie 1 | Conforme |
| Exécution avec les 3 paramètres, dossier `C:\Rapport` et fichier log absents | Création du dossier `C:\Rapport`, du fichier rapport et du fichier log ; toutes les informations système collectées et inscrites ; message `fin du script` affiché | Dossier et fichiers créés, rapport contenant nom affiché, nom réel, OS, IP, espace disque, utilisateur et date, log contenant une ligne `[OK]` par information, message `fin du script` affiché | Conforme |
| Exécution alors que le fichier rapport demandé existe déjà dans `C:\Rapport` | Message `le fichier Rapport existe deja` inscrit dans le log et affiché en console, arrêt du script avant toute collecte d'information, code de sortie 1 | Message inscrit dans le log et affiché en console, script arrêté immédiatement, code de sortie 1 | Conforme |


# 8. Évaluer
**Points faciles**
- 1. La structure de l'algorithme (§4.1), avec un bloc OK/erreur répété pour chaque information à collecter, se transposait directement en blocs `try`/`catch` PowerShell.
- 2. Les vérifications d'existence (`Test-Path`) et la création de fichiers/dossiers (`New-Item`) étaient déjà familières grâce aux scripts précédents du cours (`nettoyage.ps1`, `RapportSysteme.ps1`).

**Points difficiles**
- 1. L'étape de collecte de l'espace disque a été omise lors de la planification (§4.1) et n'a été identifiée qu'en réalisant le script — cela montre l'importance de relire le cahier des charges point par point avant de rédiger l'algorithme, plutôt que pendant l'écriture du code.
- 2. Le cahier des charges était fourni. J'ai pris beaucoup de temps à écrire une version No Code du script qui permette de couvrir fidèlement toutes les informations demandées sans en oublier aucune — c'est d'ailleurs cette relecture attentive, faite trop tard, qui a fait apparaître l'oubli de l'espace disque (voir point 1 ci-dessus).
- 3. Trouver la bonne commande pour récupérer l'adresse IP principale a été plus difficile que prévu : un premier essai avec `Get-NetIPAddress` retournait une adresse APIPA (`169.254.x.x`) d'un adaptateur inactif plutôt que la vraie adresse réseau. Il a fallu filtrer sur l'interface possédant une passerelle par défaut (`Get-NetIPConfiguration`) pour obtenir un résultat fiable.

**Améliorations possibles**
- 1. Ce script ne peut tourner que sur des machines Windows. Il serait interessant de l'adapter pour qu'il tourne sous des systèmes Linux ou d'en créer un similaire dédié aux machines Linux.
- 2. Les dossiers `C:\log` et `C:\Rapport` sont actuellement fixés en dur dans le script. Les transformer en paramètres optionnels (avec ces mêmes valeurs par défaut) rendrait le script entièrement reconfigurable sans toucher au code, au prix d'un script légèrement plus complexe.

# 9. Conclusion

Ce projet a permis de mettre en œuvre la méthode des six étapes pour développer un script PowerShell de collecte d'informations système, depuis l'analyse du cahier des charges jusqu'aux tests. Le script final répond aux exigences fonctionnelles du cahier des charges (collecte entièrement automatisée, sans interaction utilisateur, journalisation complète de chaque opération et de chaque erreur) ainsi qu'aux exigences de sécurité (vérification systématique de l'existence des fichiers et dossiers avant toute création, arrêt contrôlé du script si un rapport du même nom existe déjà).

Les tests réalisés (paramètre manquant, exécution normale, fichier rapport déjà existant) confirment que le comportement du script correspond aux résultats attendus. Le principal écart identifié — l'oubli de la collecte de l'espace disque lors de la planification — a été corrigé pendant la réalisation et documenté de façon transparente plutôt que masqué, ce qui constitue en soi un axe d'amélioration pour les prochains exercices : relire systématiquement et entièrement le cahier des charges avant de rédiger l'algorithme.

Bien que cette activité fut stressante au vu de la quantité de travail demandé, j'ai beaucoup aimé réaliser ce script et la documentation qui l'accompagne.