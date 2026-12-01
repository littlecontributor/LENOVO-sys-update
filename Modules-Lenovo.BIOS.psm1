<#
.SYNOPSIS
    Module Lenovo BIOS Management

.DESCRIPTION
    Gestion des informations BIOS Lenovo
    avant déploiement d'une mise à jour BIOS.

    Fonctions :
    - Lecture BIOS actuel
    - Détection modèle Lenovo
    - Vérification alimentation
    - Vérification batterie
    - Validation avant flash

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



#region Informations BIOS


function Get-LenovoBIOSInformation
{

try
{


    Write-LenovoLog `
    "Collecte informations BIOS"



    $BIOS =
    Get-CimInstance `
    -ClassName Win32_BIOS



    $Computer =
    Get-CimInstance `
    -ClassName Win32_ComputerSystem



    $Info =
    [PSCustomObject]@{


        Manufacturer =
        $Computer.Manufacturer


        Model =
        $Computer.Model


        SerialNumber =
        $BIOS.SerialNumber


        BIOSVersion =
        $BIOS.SMBIOSBIOSVersion


        BIOSReleaseDate =
        $BIOS.ReleaseDate


    }



    Write-LenovoLog `
    "Modèle : $($Info.Model)"



    Write-LenovoLog `
    "Numéro série : $($Info.SerialNumber)"



    Write-LenovoLog `
    "BIOS actuel : $($Info.BIOSVersion)"



    Write-LenovoLog `
    "Date BIOS : $($Info.BIOSReleaseDate)"



    return $Info


}
catch
{

    Write-LenovoLog `
    "Erreur lecture BIOS : $_" `
    "ERROR"


    return $null

}


}



#endregion



#region BIOS Registry Lenovo


function Get-LenovoBIOSRegistryInformation
{

try
{


    $RegistryPath =
    "HKLM:\HARDWARE\DESCRIPTION\System\BIOS"



    if(Test-Path $RegistryPath)
    {


        $BIOS =
        Get-ItemProperty `
        $RegistryPath



        Write-LenovoLog `
        "BIOS Vendor : $($BIOS.BiosVendor)"



        Write-LenovoLog `
        "BIOS Version registre : $($BIOS.BiosVersion)"



        return $BIOS


    }
    else
    {

        Write-LenovoLog `
        "Clé BIOS registre absente" `
        "WARNING"


        return $null

    }


}
catch
{

    Write-LenovoLog `
    "Erreur lecture registre BIOS : $_" `
    "WARNING"


    return $null

}


}



#endregion



#region Machine Type Model


function Get-LenovoMachineTypeModel
{

try
{


    $Computer =
    Get-CimInstance `
    Win32_ComputerSystem



    $Model =
    $Computer.Model



    Write-LenovoLog `
    "Machine Type Model détecté : $Model"



    return $Model


}
catch
{

    Write-LenovoLog `
    "Impossible de récupérer le MTM" `
    "WARNING"


    return $null

}


}



#endregion



#region Batterie


function Get-LenovoBatteryStatus
{

try
{


    $Battery =
    Get-CimInstance `
    Win32_Battery



    if($null -eq $Battery)
    {

        Write-LenovoLog `
        "Aucune batterie détectée"


        return [PSCustomObject]@{

            Present=$false

            Level=100

        }

    }



    $Status =
    [PSCustomObject]@{


        Present =
        $true


        Level =
        $Battery.EstimatedChargeRemaining


        Status =
        $Battery.Status

    }



    Write-LenovoLog `
    "Batterie : $($Status.Level)%"



    return $Status


}
catch
{

    Write-LenovoLog `
    "Erreur lecture batterie : $_" `
    "WARNING"


    return $null

}


}



#endregion



#region Alimentation secteur


function Test-LenovoACPower
{

try
{


    $BatteryStatus =
    Get-CimInstance `
    -Namespace root\wmi `
    -ClassName BatteryStatus



    foreach($Battery in $BatteryStatus)
    {


        if($Battery.PowerOnline)
        {

            Write-LenovoLog `
            "Alimentation secteur OK"


            return $true

        }

    }



    Write-LenovoLog `
    "Alimentation secteur absente" `
    "WARNING"



    return $false


}
catch
{

    Write-LenovoLog `
    "Impossible de vérifier alimentation" `
    "WARNING"



    return $true

}


}



#endregion



#region Validation Flash BIOS


function Test-LenovoBIOSUpdatePrerequisites
{

param(

    [int]
    $MinimumBatteryLevel = 50

)



$Result = $true



Write-LenovoLog `
"Validation prérequis mise à jour BIOS"



#
# Batterie
#

$Battery =
Get-LenovoBatteryStatus



if(
    $Battery.Present
)
{

    if(
        $Battery.Level -lt $MinimumBatteryLevel
    )
    {

        Write-LenovoLog `
        "Batterie insuffisante ($($Battery.Level)%)" `
        "ERROR"


        $Result = $false

    }

}



#
# Secteur
#

if(
    !(Test-LenovoACPower)
)
{

    Write-LenovoLog `
    "Le secteur est recommandé avant flash BIOS" `
    "WARNING"


}



if($Result)
{

    Write-LenovoLog `
    "Prérequis BIOS validés"

}
else
{

    Write-LenovoLog `
    "Prérequis BIOS non validés" `
    "ERROR"

}



return $Result


}



#endregion



#region Comparaison


function Compare-LenovoBIOSVersion
{

param(

    [string]
    $CurrentBIOS,


    [string]
    $TargetBIOS

)



Write-LenovoLog `
"Comparaison BIOS : actuel=$CurrentBIOS cible=$TargetBIOS"



if(
    $CurrentBIOS -eq $TargetBIOS
)
{

    Write-LenovoLog `
    "BIOS déjà à jour"



    return $false

}
else
{

    Write-LenovoLog `
    "Différence BIOS détectée"



    return $true

}


}



#endregion



#region Export


Export-ModuleMember `
-Function `

Get-LenovoBIOSInformation,

Get-LenovoBIOSRegistryInformation,

Get-LenovoMachineTypeModel,

Get-LenovoBatteryStatus,

Test-LenovoACPower,

Test-LenovoBIOSUpdatePrerequisites,

Compare-LenovoBIOSVersion


#endregion
