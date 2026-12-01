<#
.SYNOPSIS
    Script de prérequis MECM
    Lenovo System Update 5.08.03.59

.DESCRIPTION
    Vérifie si le poste est éligible
    avant installation.

.RETURN
    0 = OK
    1 = Refus

.VERSION
    1.0
#>


#region Variables


$LogFile =
"C:\Windows\Temp\MECM_Lenovo_Requirement.log"


$MinimumFreeSpaceGB = 5


#endregion



#region Log


function Write-RequirementLog
{

param(
[string]$Message
)


$Date =
Get-Date `
-Format "yyyy-MM-dd HH:mm:ss"


Add-Content `
-Path $LogFile `
-Value "$Date : $Message"


}



#endregion



#region Constructeur


function Test-Lenovo
{

try
{


$Manufacturer =
(
Get-CimInstance `
-ClassName Win32_ComputerSystem
).Manufacturer



Write-RequirementLog `
"Constructeur détecté : $Manufacturer"



if(
$Manufacturer -match "Lenovo"
)
{

return $true

}


return $false


}
catch
{

Write-RequirementLog `
"Erreur constructeur : $_"


return $false

}

}



#endregion



#region OS


function Test-WindowsVersion
{

try
{


$OS =
Get-CimInstance `
-ClassName Win32_OperatingSystem



Write-RequirementLog `
"Système : $($OS.Caption)"



if(
$OS.Caption -match "Windows 10"
-or
$OS.Caption -match "Windows 11"
)
{

return $true

}


return $false


}
catch
{

return $false

}

}



function Test-Architecture
{


$Architecture =
(
Get-CimInstance `
Win32_OperatingSystem
).OSArchitecture



Write-RequirementLog `
"Architecture : $Architecture"



if(
$Architecture -match "64"
)
{

return $true

}


return $false


}



#endregion



#region Stockage


function Test-DiskSpace
{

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



Write-RequirementLog `
"Espace libre : $FreeGB Go"



if(
$FreeGB -ge $MinimumFreeSpaceGB
)
{

return $true

}


return $false


}
catch
{

return $false

}

}



#endregion



#region Lenovo Model


function Test-LenovoModel
{

try
{


$Model =
(
Get-CimInstance `
Win32_ComputerSystem
).Model



Write-RequirementLog `
"Modèle : $Model"



if(
[String]::IsNullOrWhiteSpace($Model)
)
{

return $false

}


return $true


}
catch
{

return $false

}

}



#endregion



#region Source MECM


function Test-SourceFiles
{


$Installer =
Join-Path `
$PSScriptRoot `
"system_update_5.08.03.59.exe"



Write-RequirementLog `
"Recherche installateur : $Installer"



if(
Test-Path $Installer
)
{

return $true

}
else
{

return $false

}


}



#endregion



#region Vérification PowerShell


function Test-PowerShellVersion
{


$Version =
$PSVersionTable.PSVersion.Major



Write-RequirementLog `
"Version PowerShell : $Version"



if(
$Version -ge 5
)
{

return $true

}


return $false


}



#endregion



#region Contrôle installation concurrente


function Test-LenovoProcess
{

$Process =
Get-Process `
-Name "tvsu" `
-ErrorAction SilentlyContinue



if($Process)
{

Write-RequirementLog `
"Lenovo System Update déjà en cours"


return $false

}


return $true

}



#endregion



#region Exécution principale


try
{


Write-RequirementLog `
"Début validation prérequis Lenovo"



$Result = $true



if(
!(Test-Lenovo)
)
{
    Write-RequirementLog `
    "Machine non Lenovo"

    $Result=$false
}



if(
!(Test-WindowsVersion)
)
{
    Write-RequirementLog `
    "Windows non supporté"

    $Result=$false
}



if(
!(Test-Architecture)
)
{
    Write-RequirementLog `
    "Architecture non supportée"

    $Result=$false
}



if(
!(Test-DiskSpace)
)
{
    Write-RequirementLog `
    "Espace disque insuffisant"

    $Result=$false
}



if(
!(Test-LenovoModel)
)
{
    Write-RequirementLog `
    "Modèle Lenovo inconnu"

    $Result=$false
}



if(
!(Test-PowerShellVersion)
)
{
    Write-RequirementLog `
    "PowerShell incompatible"

    $Result=$false
}



if(
!(Test-LenovoProcess)
)
{
    $Result=$false
}



if($Result)
{

Write-RequirementLog `
"Tous les prérequis sont validés"


exit 0

}
else
{

Write-RequirementLog `
"Prérequis non validés"


exit 1

}


}
catch
{

Write-RequirementLog `
"Erreur générale : $_"


exit 1

}
