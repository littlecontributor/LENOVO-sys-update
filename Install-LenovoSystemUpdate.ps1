<#
.SYNOPSIS
    Déploiement Lenovo System Update 5.08.03.59 avec gestion BIOS MECM

.DESCRIPTION
    Script d'installation entreprise Lenovo System Update.
    Compatible MECM Current Branch 2509.
    
    Fonctionnalités :
    - Installation silencieuse Lenovo System Update
    - Journalisation
    - Détection Lenovo
    - Contrôles prérequis
    - Gestion BitLocker avant BIOS
    - Retour codes MECM

.VERSION
    1.0

.AUTHOR
    Administration Poste de Travail
#>


#region Variables

$ScriptVersion = "1.0"

$LogRoot = "C:\_Build\logs"

$LogFile = Join-Path $LogRoot "Lenovo_SystemUpdate.log"

$InstallLog = Join-Path $LogRoot "LENOVO_SystemUpdate_install.log"


$SystemUpdateInstaller = Join-Path `
    $PSScriptRoot `
    "system_update_5.08.03.59.exe"


$SystemUpdatePath = "${env:ProgramFiles(x86)}\Lenovo\System Update"


$TVSU = Join-Path `
    $SystemUpdatePath `
    "tvsu.exe"


$ReturnCode = 0


#endregion



#region Fonctions générales


function Initialize-Log
{

    if (!(Test-Path $LogRoot))
    {
        New-Item `
            -Path $LogRoot `
            -ItemType Directory `
            -Force | Out-Null
    }


    if (Test-Path $LogFile)
    {
        $Size = (Get-Item $LogFile).Length / 1MB

        if ($Size -gt 5)
        {
            Rename-Item `
                $LogFile `
                "$LogFile.old" `
                -Force
        }
    }

}



function Write-Log
{
    param(
        [Parameter(Mandatory)]
        [string]$Message,

        [ValidateSet(
            "INFO",
            "WARNING",
            "ERROR")]
        [string]$Level="INFO"
    )


    $TimeStamp = Get-Date `
        -Format "yyyy-MM-dd HH:mm:ss"


    $Entry = "$TimeStamp [$Level] $Message"


    Add-Content `
        -Path $LogFile `
        -Value $Entry


    Write-Output $Entry
}



function Exit-MECM
{
    param(
        [int]$Code
    )


    Write-Log `
        "Fin du script. Code retour MECM : $Code"


    exit $Code
}



#endregion



#region Vérifications système


function Test-Administrator
{

    $CurrentUser =
        [Security.Principal.WindowsIdentity]::GetCurrent()


    $Principal =
        New-Object Security.Principal.WindowsPrincipal(
            $CurrentUser
        )


    if(
        $Principal.IsInRole(
            [Security.Principal.WindowsBuiltInRole]::Administrator
        )
    )
    {
        Write-Log "Exécution avec privilèges administrateur OK"
        return $true
    }
    else
    {
        Write-Log `
            "Le script doit être exécuté en administrateur" `
            "ERROR"

        return $false
    }

}



function Test-LenovoComputer
{

    try
    {

        $Manufacturer =
            (Get-CimInstance `
                -ClassName Win32_ComputerSystem
             ).Manufacturer


        Write-Log `
            "Constructeur détecté : $Manufacturer"


        if(
            $Manufacturer -match "Lenovo"
        )
        {
            Write-Log "Machine Lenovo détectée"
            return $true
        }
        else
        {
            Write-Log `
                "Machine non Lenovo, arrêt du traitement" `
                "WARNING"

            return $false
        }

    }
    catch
    {

        Write-Log `
            "Erreur détection constructeur : $_" `
            "ERROR"

        return $false
    }

}



function Get-LenovoModel
{

    try
    {

        $Computer =
            Get-CimInstance `
                Win32_ComputerSystem


        $Model =
            $Computer.Model


        Write-Log `
            "Modèle Lenovo : $Model"


        return $Model

    }
    catch
    {
        Write-Log `
            "Impossible de récupérer le modèle" `
            "ERROR"

        return $null
    }

}



#endregion



#region Batterie et alimentation


function Test-ACPower
{

    try
    {

        $Battery =
            Get-CimInstance `
            -ClassName Win32_Battery


        if($null -eq $Battery)
        {
            Write-Log `
                "Aucune batterie détectée, poste fixe probable"

            return $true
        }


        $Power =
            Get-CimInstance `
            -Namespace root\wmi `
            -ClassName BatteryStatus


        if(
            $Power.PowerOnline -contains $true
        )
        {
            Write-Log `
                "Alimentation secteur détectée"

            return $true
        }
        else
        {
            Write-Log `
                "Le poste fonctionne sur batterie" `
                "WARNING"

            return $false
        }

    }
    catch
    {

        Write-Log `
            "Impossible de déterminer l'alimentation" `
            "WARNING"

        return $true

    }

}



function Get-BatteryLevel
{

    try
    {

        $Battery =
            Get-CimInstance `
            Win32_Battery


        if($Battery)
        {

            Write-Log `
            "Niveau batterie : $($Battery.EstimatedChargeRemaining)%"

            return `
            $Battery.EstimatedChargeRemaining

        }

        return 100

    }
    catch
    {
        return 100
    }

}


#endregion



#region BitLocker


function Test-BitLocker
{

    try
    {

        $Volumes =
            Get-BitLockerVolume `
            -ErrorAction Stop


        foreach($Volume in $Volumes)
        {

            if(
                $Volume.ProtectionStatus -eq 1
            )
            {

                Write-Log `
                "BitLocker actif sur $($Volume.MountPoint)"

                return $true

            }

        }


        Write-Log `
        "Aucun volume BitLocker actif"


        return $false

    }
    catch
    {

        Write-Log `
        "Impossible de vérifier BitLocker" `
        "WARNING"


        return $false

    }

}



function Suspend-BitLockerProtection
{

    try
    {

        Write-Log `
        "Suspension BitLocker avant mise à jour BIOS"


        Suspend-BitLocker `
            -MountPoint "C:" `
            -RebootCount 1 `
            -ErrorAction Stop


        Write-Log `
        "BitLocker suspendu avec succès"


        return $true

    }
    catch
    {

        Write-Log `
        "Erreur suspension BitLocker : $_" `
        "ERROR"


        return $false
    }

}


#endregion



#region Installation Lenovo System Update


function Install-LenovoSystemUpdate
{


    if(Test-Path $TVSU)
    {
        Write-Log `
        "Lenovo System Update déjà installé"

        return $true
    }



    if(!(Test-Path $SystemUpdateInstaller))
    {

        Write-Log `
        "Installateur introuvable : $SystemUpdateInstaller" `
        "ERROR"


        return $false
    }



    Write-Log `
    "Installation Lenovo System Update 5.08.03.59"



    $Arguments =
    "/SP- /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /LOG=`"$InstallLog`""


    $Process =
        Start-Process `
        -FilePath $SystemUpdateInstaller `
        -ArgumentList $Arguments `
        -Wait `
        -PassThru



    Write-Log `
    "Code retour installation : $($Process.ExitCode)"



    Start-Sleep -Seconds 15



    if(Test-Path $TVSU)
    {

        Write-Log `
        "Installation Lenovo System Update réussie"

        return $true

    }
    else
    {

        Write-Log `
        "Lenovo System Update absent après installation" `
        "ERROR"


        return $false
    }

}


#endregion
