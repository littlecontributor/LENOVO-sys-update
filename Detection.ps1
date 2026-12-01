<#
.SYNOPSIS
    Méthode de détection MECM
    Lenovo System Update 5.08.03.59

.DESCRIPTION
    Retour :
    0 = Application détectée
    1 = Application absente

.VERSION
    1.0
#>


#region Variables


$MinimumVersion = [version]"5.08.03.59"


$SystemUpdatePath =
"${env:ProgramFiles(x86)}\Lenovo\System Update"


$TVSU =
Join-Path `
$SystemUpdatePath `
"tvsu.exe"


$Uninstaller =
Join-Path `
$SystemUpdatePath `
"unins000.exe"


$RegistryPaths = @(

"HKLM:\SOFTWARE\Lenovo\System Update",

"HKLM:\SOFTWARE\WOW6432Node\Lenovo\System Update",

"HKLM:\SOFTWARE\Policies\Lenovo\System Update"

)


#endregion



#region Fonctions


function Write-DetectionLog
{

param(
[string]$Message
)


$Log =
"C:\Windows\Temp\MECM_Lenovo_Detection.log"


$Date =
Get-Date -Format "yyyy-MM-dd HH:mm:ss"


Add-Content `
-Path $Log `
-Value "$Date : $Message"


}



function Test-LenovoManufacturer
{

try
{

$Manufacturer =
(
Get-CimInstance `
Win32_ComputerSystem
).Manufacturer


Write-DetectionLog `
"Constructeur : $Manufacturer"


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

return $false

}

}



function Test-SystemUpdateFile
{


if(
Test-Path $TVSU
)
{

Write-DetectionLog `
"TVSU trouvé : $TVSU"


return $true

}
else
{

Write-DetectionLog `
"TVSU absent"


return $false

}


}



function Get-SystemUpdateVersion
{


try
{

$File =
Get-Item `
$TVSU `
-ErrorAction Stop


$Version =
[version]$File.VersionInfo.FileVersion


Write-DetectionLog `
"Version trouvée : $Version"



return $Version


}
catch
{

return $null

}


}



function Test-Uninstaller
{


if(
Test-Path $Uninstaller
)
{

Write-DetectionLog `
"Désinstalleur trouvé"


return $true

}


Write-DetectionLog `
"Désinstalleur absent"


return $false


}



function Test-LenovoRegistry
{


$Found = $false


foreach($Path in $RegistryPaths)
{

if(
Test-Path $Path
)
{

Write-DetectionLog `
"Clé registre trouvée : $Path"


$Found = $true

}

}


return $Found


}



#endregion



#region Detection MECM


try
{


Write-DetectionLog `
"Début détection Lenovo System Update"



#
# Vérification constructeur
#

if(
!(Test-LenovoManufacturer)
)
{

Write-DetectionLog `
"Poste non Lenovo"


exit 1

}



#
# Vérification TVSU
#

if(
!(Test-SystemUpdateFile)
)
{

Write-DetectionLog `
"Lenovo System Update absent"


exit 1

}



#
# Vérification version
#

$InstalledVersion =
Get-SystemUpdateVersion



if(
$null -eq $InstalledVersion
)
{

Write-DetectionLog `
"Version impossible à lire"


exit 1

}



if(
$InstalledVersion -lt $MinimumVersion
)
{

Write-DetectionLog `
"Version trop ancienne : $InstalledVersion"


exit 1

}



#
# Vérification désinstallation
#

if(
!(Test-Uninstaller)
)
{

Write-DetectionLog `
"Désinstalleur absent"


exit 1

}



#
# Vérification registre
#

if(
!(Test-LenovoRegistry)
)
{

Write-DetectionLog `
"Configuration registre absente"


exit 1

}



Write-DetectionLog `
"Lenovo System Update détecté correctement"


exit 0


}
catch
{

Write-DetectionLog `
"Erreur détection : $_"


exit 1

}
