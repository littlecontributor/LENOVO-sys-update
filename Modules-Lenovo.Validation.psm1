<#
.SYNOPSIS
    Module de validation Lenovo System Update

.DESCRIPTION
    Vérification des prérequis avant déploiement Lenovo System Update.

    Compatible :
    - MECM Current Branch 2509
    - Windows 10/11 x64
    - Lenovo System Update 5.08.x

.VERSION
    1.0
#>


#region Import Logging

$LoggingModule =
Join-Path `
$PSScriptRoot `
"Lenovo.Logging.psm1"


if(Test-Path $LoggingModule)
{
    Import-Module `
    $LoggingModule `
    -Force
}


#endregion



#region Constructeur Lenovo


function Test-LenovoManufacturer
{

    try
    {

        $Computer =
        Get-CimInstance `
        -ClassName Win32_ComputerSystem



        $Manufacturer =
        $Computer.Manufacturer



        Write-LenovoLog `
        "Constructeur détecté : $Manufacturer"



        if(
            $Manufacturer -match "Lenovo"
        )
        {

            Write-LenovoLog `
            "Constructeur Lenovo confirmé"


            return $true

        }
        else
        {

            Write-LenovoLog `
            "Ce poste n'est pas un Lenovo" `
            "WARNING"


            return $false

        }


    }
    catch
    {

        Write-LenovoLog `
        "Erreur détection constructeur : $_" `
        "ERROR"


        return $false

    }

}



#endregion



#region Informations machine Lenovo


function Get-LenovoComputerInfo
{

    try
    {


        $Computer =
        Get-CimInstance `
        Win32_ComputerSystem



        $BIOS =
        Get-CimInstance `
        Win32_BIOS



        $Info = [PSCustomObject]@{


            Manufacturer =
            $Computer.Manufacturer


            Model =
            $Computer.Model


            SerialNumber =
            $BIOS.SerialNumber


            BIOSVersion =
            $BIOS.SMBIOSBIOSVersion


            BIOSDate =
            $BIOS.ReleaseDate


        }



        Write-LenovoLog `
        "Modèle : $($Info.Model)"


        Write-LenovoLog `
        "Numéro série : $($Info.SerialNumber)"


        Write-LenovoLog `
        "BIOS actuel : $($Info.BIOSVersion)"


        return $Info


    }
    catch
    {

        Write-LenovoLog `
        "Impossible de récupérer les informations machine : $_" `
        "ERROR"


        return $null

    }

}



#endregion



#region Système


function Test-SupportedWindows
{

    try
    {


        $OS =
        Get-CimInstance `
        Win32_OperatingSystem



        Write-LenovoLog `
        "Système détecté : $($OS.Caption)"



        if(
            $OS.Caption -match "Windows 10" `
            -or
            $OS.Caption -match "Windows 11"
        )
        {

            Write-LenovoLog `
            "Version Windows supportée"


            return $true

        }
        else
        {

            Write-LenovoLog `
            "Version Windows non supportée" `
            "WARNING"


            return $false

        }

    }
    catch
    {

        Write-LenovoLog `
        "Erreur vérification Windows : $_" `
        "ERROR"


        return $false

    }

}



function Test-SystemArchitecture
{

    $Architecture =
    (Get-CimInstance Win32_OperatingSystem).OSArchitecture



    Write-LenovoLog `
    "Architecture : $Architecture"



    if(
        $Architecture -match "64"
    )
    {

        return $true

    }
    else
    {

        Write-LenovoLog `
        "Système 32 bits non supporté" `
        "WARNING"


        return $false

    }

}



#endregion



#region Stockage


function Test-FreeDiskSpace
{

    param(
        [int]
        $MinimumGB = 5
    )


    try
    {


        $Disk =
        Get-CimInstance `
        Win32_LogicalDisk `
        -Filter "DeviceID='C:'"



        $FreeGB =
        [math]::Round(
        $Disk.FreeSpace / 1GB,
        2
        )



        Write-LenovoLog `
        "Espace libre C: $FreeGB Go"



        if(
            $FreeGB -ge $MinimumGB
        )
        {

            return $true

        }
        else
        {

            Write-LenovoLog `
            "Espace disque insuffisant" `
            "ERROR"


            return $false

        }


    }
    catch
    {

        Write-LenovoLog `
        "Impossible de vérifier l'espace disque : $_" `
        "ERROR"


        return $false

    }

}



#endregion



#region MECM


function Test-RunningAsSystem
{

    $Identity =
    [Security.Principal.WindowsIdentity]::GetCurrent()



    $Name =
    $Identity.Name



    Write-LenovoLog `
    "Compte d'exécution : $Name"



    if(
        $Name -match "SYSTEM"
    )
    {

        Write-LenovoLog `
        "Exécution MECM SYSTEM détectée"


        return $true

    }
    else
    {

        Write-LenovoLog `
        "Exécution utilisateur détectée"


        return $false

    }

}



#endregion



#region Validation globale


function Test-LenovoPrerequisites
{

    $Result = $true



    Write-LenovoLog `
    "Début validation des prérequis Lenovo"



    if(
        !(Test-LenovoManufacturer)
    )
    {
        $Result = $false
    }



    if(
        !(Test-SupportedWindows)
    )
    {
        $Result = $false
    }



    if(
        !(Test-SystemArchitecture)
    )
    {
        $Result = $false
    }



    if(
        !(Test-FreeDiskSpace)
    )
    {
        $Result = $false
    }



    if($Result)
    {

        Write-LenovoLog `
        "Tous les prérequis sont validés"

    }
    else
    {

        Write-LenovoLog `
        "Échec validation des prérequis" `
        "ERROR"

    }



    return $Result

}



#endregion



#region Export


Export-ModuleMember `
-Function `
Test-LenovoManufacturer,
Get-LenovoComputerInfo,
Test-SupportedWindows,
Test-SystemArchitecture,
Test-FreeDiskSpace,
Test-RunningAsSystem,
Test-LenovoPrerequisites


#endregion
