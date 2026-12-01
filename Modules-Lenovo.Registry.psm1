<#
.SYNOPSIS
    Module de configuration registre Lenovo System Update

.DESCRIPTION
    Gestion des paramètres Lenovo System Update
    pour un environnement entreprise MECM.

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



#region Variables Lenovo Registry


$LenovoRegistryPaths = @(

    "HKLM:\SOFTWARE\Lenovo\System Update",

    "HKLM:\SOFTWARE\WOW6432Node\Lenovo\System Update",

    "HKLM:\SOFTWARE\Policies\Lenovo\System Update"

)



#endregion



#region Fonctions registre


function Test-LenovoRegistryPath
{

param(
    [Parameter(Mandatory)]
    [string]
    $Path
)


try
{

    if(Test-Path $Path)
    {

        return $true

    }
    else
    {

        return $false

    }

}
catch
{

    return $false

}

}





function New-LenovoRegistryPath
{

param(
    [Parameter(Mandatory)]
    [string]
    $Path
)



try
{

    if(!(Test-Path $Path))
    {

        New-Item `
        -Path $Path `
        -Force |
        Out-Null


        Write-LenovoLog `
        "Création clé registre : $Path"

    }


    return $true


}
catch
{

    Write-LenovoLog `
    "Erreur création registre $Path : $_" `
    "ERROR"


    return $false

}


}





function Set-LenovoRegistryValue
{

param(

    [Parameter(Mandatory)]
    [string]
    $Path,


    [Parameter(Mandatory)]
    [string]
    $Name,


    [Parameter(Mandatory)]
    $Value,


    [ValidateSet(
        "String",
        "DWord",
        "MultiString"
    )]

    [string]
    $Type="String"

)



try
{


    New-LenovoRegistryPath `
    -Path $Path |
    Out-Null



    New-ItemProperty `
    -Path $Path `
    -Name $Name `
    -Value $Value `
    -PropertyType $Type `
    -Force |
    Out-Null



    Write-LenovoLog `
    "Registre appliqué : $Path\$Name = $Value"



    return $true


}
catch
{


    Write-LenovoLog `
    "Erreur écriture registre : $_" `
    "ERROR"


    return $false

}


}



#endregion



#region Configuration System Update


function Set-LenovoSystemUpdateEnterpriseMode
{

<#
    Configuration destinée au déploiement entreprise.
    Les valeurs sont centralisées ici afin de faciliter
    les évolutions futures Lenovo System Update.
#>


try
{


    Write-LenovoLog `
    "Application configuration Lenovo System Update"



    $BasePath =
    "HKLM:\SOFTWARE\Policies\Lenovo\System Update"



    New-LenovoRegistryPath `
    $BasePath |
    Out-Null



    #
    # Désactivation du lancement automatique
    #

    Set-LenovoRegistryValue `
    -Path $BasePath `
    -Name "SchedulerAbility" `
    -Value "NO"



    #
    # Suppression des notifications utilisateur
    #

    Set-LenovoRegistryValue `
    -Path $BasePath `
    -Name "DisplayNotification" `
    -Value "NO"



    #
    # Pas de demande utilisateur
    #

    Set-LenovoRegistryValue `
    -Path $BasePath `
    -Name "AskBeforeInstalling" `
    -Value "NO"



    Write-LenovoLog `
    "Configuration Enterprise Lenovo appliquée"



    return $true


}
catch
{

    Write-LenovoLog `
    "Erreur configuration Lenovo : $_" `
    "ERROR"


    return $false

}



}



#endregion



#region Sauvegarde configuration


function Export-LenovoRegistryBackup
{

param(
    [string]
    $BackupPath =
    "C:\_Build\logs\LenovoRegistryBackup.reg"
)



try
{


    reg.exe export `
    "HKLM\SOFTWARE\Policies\Lenovo" `
    $BackupPath `
    /y |
    Out-Null



    Write-LenovoLog `
    "Sauvegarde registre créée : $BackupPath"



    return $true


}
catch
{

    Write-LenovoLog `
    "Impossible de sauvegarder registre : $_" `
    "WARNING"


    return $false

}


}



#endregion



#region Nettoyage


function Remove-LenovoRegistryConfiguration
{


try
{


    Write-LenovoLog `
    "Suppression configuration Lenovo personnalisée"



    Remove-ItemProperty `
    -Path `
    "HKLM:\SOFTWARE\Policies\Lenovo\System Update" `
    -Name "*" `
    -ErrorAction SilentlyContinue



    return $true


}
catch
{

    Write-LenovoLog `
    "Erreur nettoyage registre : $_" `
    "WARNING"


    return $false

}


}



#endregion



#region Export


Export-ModuleMember `
-Function `

Test-LenovoRegistryPath,

New-LenovoRegistryPath,

Set-LenovoRegistryValue,

Set-LenovoSystemUpdateEnterpriseMode,

Export-LenovoRegistryBackup,

Remove-LenovoRegistryConfiguration


#endregion
