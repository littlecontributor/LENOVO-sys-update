<#
.SYNOPSIS
    Module Lenovo System Update 5.08.x

.DESCRIPTION
    Gestion Lenovo System Update en mode entreprise.

    Fonctions :
    - Détection TVSU
    - Recherche updates
    - Filtrage BIOS
    - Installation silencieuse
    - Gestion codes retour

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



#region Variables


$LenovoSystemUpdatePath =
"${env:ProgramFiles(x86)}\Lenovo\System Update"



$TVSU =
Join-Path `
$LenovoSystemUpdatePath `
"tvsu.exe"



$ExportFolder =
"C:\_Build\logs\Lenovo"



$SearchResult =
Join-Path `
$ExportFolder `
"Lenovo_Update_Search.xml"



$InstallLog =
Join-Path `
$ExportFolder `
"Lenovo_Update_Install.log"



#endregion



#region Initialisation


function Initialize-LenovoSystemUpdateModule
{

    try
    {

        if(!(Test-Path $ExportFolder))
        {

            New-Item `
            -Path $ExportFolder `
            -ItemType Directory `
            -Force |
            Out-Null

        }



        Write-LenovoLog `
        "Initialisation module Lenovo System Update"


        return $true

    }
    catch
    {

        Write-LenovoLog `
        "Erreur initialisation module System Update : $_" `
        "ERROR"


        return $false

    }

}



#endregion



#region Détection Lenovo System Update


function Get-LenovoSystemUpdatePath
{

    if(Test-Path $TVSU)
    {

        Write-LenovoLog `
        "TVSU trouvé : $TVSU"


        return $TVSU

    }
    else
    {

        Write-LenovoLog `
        "tvSU.exe introuvable" `
        "ERROR"


        return $null

    }

}





function Get-LenovoSystemUpdateVersion
{

    try
    {

        $Exe =
        Get-Item `
        $TVSU `
        -ErrorAction Stop



        $Version =
        $Exe.VersionInfo.FileVersion



        Write-LenovoLog `
        "Version Lenovo System Update : $Version"



        return $Version

    }
    catch
    {

        Write-LenovoLog `
        "Impossible récupérer version TVSU : $_" `
        "WARNING"


        return $null

    }

}



#endregion



#region Exécution TVSU


function Invoke-LenovoSystemUpdate
{

param(

    [Parameter(Mandatory)]
    [string]
    $Arguments

)



try
{


    Write-LenovoLog `
    "Commande exécutée : tvsu.exe $Arguments"



    $Process =
    Start-Process `
    -FilePath $TVSU `
    -ArgumentList $Arguments `
    -Wait `
    -PassThru `
    -WindowStyle Hidden



    Write-LenovoLog `
    "Code retour TVSU : $($Process.ExitCode)"



    return $Process.ExitCode


}
catch
{

    Write-LenovoLog `
    "Erreur exécution TVSU : $_" `
    "ERROR"


    return -1

}


}



#endregion



#region Recherche mises à jour


function Search-LenovoUpdates
{

try
{


    Write-LenovoLog `
    "Début recherche mises à jour Lenovo"



    #
    # Command Line Mode Lenovo
    # Recherche uniquement
    #


    $Arguments =
    "/CM -search A -exporttowmi"



    $Result =
    Invoke-LenovoSystemUpdate `
    -Arguments $Arguments



    if($Result -eq 0)
    {

        Write-LenovoLog `
        "Recherche Lenovo terminée"



        return $true

    }
    else
    {

        Write-LenovoLog `
        "Recherche Lenovo retour code $Result" `
        "WARNING"



        return $false

    }


}
catch
{

    Write-LenovoLog `
    "Erreur recherche Lenovo : $_" `
    "ERROR"


    return $false

}


}



#endregion



#region BIOS


function Search-LenovoBIOSUpdate
{

<#
    Analyse la présence d'un package BIOS.
    Lenovo System Update réalise la correspondance
    modèle/version automatiquement.
#>


try
{


    Write-LenovoLog `
    "Recherche mise à jour BIOS uniquement"



    $Arguments =
    "/CM -search A -packagetypes BIOS"



    $Result =
    Invoke-LenovoSystemUpdate `
    -Arguments $Arguments



    if($Result -eq 0)
    {

        Write-LenovoLog `
        "Recherche BIOS terminée"



        return $true

    }
    else
    {

        Write-LenovoLog `
        "Aucun BIOS disponible ou erreur"

        return $false

    }


}
catch
{

    Write-LenovoLog `
    "Erreur recherche BIOS : $_" `
    "ERROR"


    return $false

}


}



#endregion



#region Installation BIOS


function Install-LenovoBIOSUpdate
{


try
{


    Write-LenovoLog `
    "Début installation BIOS"



    #
    # Installation automatique
    # packages BIOS uniquement
    #


    $Arguments =
    "/CM -action INSTALL -packagetypes BIOS -includerebootpackages 3 -noicon"



    $Result =
    Invoke-LenovoSystemUpdate `
    -Arguments $Arguments



    switch($Result)
    {


        0
        {

            Write-LenovoLog `
            "Installation BIOS terminée avec succès"


            return 0

        }


        3010
        {

            Write-LenovoLog `
            "BIOS installé, redémarrage requis"


            return 3010

        }


        default
        {

            Write-LenovoLog `
            "Erreur installation BIOS code $Result" `
            "ERROR"


            return $Result

        }

    }


}
catch
{

    Write-LenovoLog `
    "Exception installation BIOS : $_" `
    "ERROR"


    return 1

}


}



#endregion



#region Vérification


function Test-LenovoSystemUpdateInstalled
{

    if(Test-Path $TVSU)
    {

        Write-LenovoLog `
        "Lenovo System Update opérationnel"


        return $true

    }
    else
    {

        Write-LenovoLog `
        "Lenovo System Update absent" `
        "ERROR"


        return $false

    }

}



#endregion



#region Export


Export-ModuleMember `
-Function `

Initialize-LenovoSystemUpdateModule,

Get-LenovoSystemUpdatePath,

Get-LenovoSystemUpdateVersion,

Invoke-LenovoSystemUpdate,

Search-LenovoUpdates,

Search-LenovoBIOSUpdate,

Install-LenovoBIOSUpdate,

Test-LenovoSystemUpdateInstalled


#endregion
