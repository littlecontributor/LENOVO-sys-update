<#
.SYNOPSIS
    Désinstallation Lenovo System Update 5.08.03.59

.DESCRIPTION
    Script MECM de désinstallation silencieuse.

    Actions :
    - Arrêt processus Lenovo
    - Désinstallation silencieuse
    - Nettoyage configuration entreprise
    - Vérification suppression
    - Retour codes MECM

.RETURN
    0    Succès
    3010 Redémarrage nécessaire
    autre Erreur

.VERSION
    1.0
#>


#region Variables


$LogPath =
"C:\_Build\logs"


$LogFile =
Join-Path `
$LogPath `
"LENOVO_SystemUpdate_Uninstall.log"



$InstallPath =
"${env:ProgramFiles(x86)}\Lenovo\System Update"



$Uninstaller =
Join-Path `
$InstallPath `
"unins000.exe"



#endregion



#region Logging


function Write-UninstallLog
{

param(
[string]$Message,
[string]$Level="INFO"
)


try
{

if(!(Test-Path $LogPath))
{

New-Item `
-Path $LogPath `
-ItemType Directory `
-Force |
Out-Null

}



$Date =
Get-Date `
-Format "yyyy-MM-dd HH:mm:ss"



Add-Content `
-Path $LogFile `
-Value "$Date [$Level] $Message" `
-Encoding UTF8


}
catch
{

}

}



#endregion



#region Arrêt processus


function Stop-LenovoProcesses
{


$Processes = @(

"tvsu",

"tvnserver",

"SUService",

"Lenovo.Modern.ImController"

)



foreach($ProcessName in $Processes)
{

try
{

$Process =
Get-Process `
-Name $ProcessName `
-ErrorAction SilentlyContinue



if($Process)
{

Write-UninstallLog `
"Arrêt processus $ProcessName"



Stop-Process `
-Name $ProcessName `
-Force `
-ErrorAction SilentlyContinue

}


}
catch
{

Write-UninstallLog `
"Impossible arrêter $ProcessName" `
"WARNING"

}


}


}



#endregion



#region Nettoyage registre


function Remove-LenovoRegistryConfiguration
{


$RegistryPaths = @(

"HKLM:\SOFTWARE\Policies\Lenovo\System Update",

"HKLM:\SOFTWARE\Lenovo\System Update",

"HKLM:\SOFTWARE\WOW6432Node\Lenovo\System Update"

)



foreach($Path in $RegistryPaths)
{

try
{

if(Test-Path $Path)
{

Write-UninstallLog `
"Suppression registre : $Path"



Remove-Item `
-Path $Path `
-Recurse `
-Force `
-ErrorAction SilentlyContinue

}

}
catch
{

Write-UninstallLog `
"Erreur suppression registre $Path" `
"WARNING"

}

}


}



#endregion



#region Désinstallation


function Invoke-LenovoUninstall
{


if(!(Test-Path $Uninstaller))
{

Write-UninstallLog `
"Désinstalleur absent : $Uninstaller"



return 0

}



try
{


Write-UninstallLog `
"Lancement désinstallation Lenovo System Update"



$Process =
Start-Process `
-FilePath $Uninstaller `
-ArgumentList "/VERYSILENT /NORESTART /LOG=`"$LogPath\LENOVO_SystemUpdate_Uninstall_Internal.log`"" `
-Wait `
-PassThru `
-WindowStyle Hidden



$ExitCode =
$Process.ExitCode



Write-UninstallLog `
"Code retour désinstallation : $ExitCode"



return $ExitCode


}
catch
{

Write-UninstallLog `
"Erreur désinstallation : $_" `
"ERROR"



return 1

}


}



#endregion



#region Vérification


function Test-LenovoSystemUpdateRemoved
{


if(Test-Path $InstallPath)
{

Write-UninstallLog `
"Dossier Lenovo System Update encore présent"



return $false

}



Write-UninstallLog `
"Lenovo System Update supprimé"



return $true


}



#endregion



#region Main


try
{


Write-UninstallLog `
"===== Début désinstallation Lenovo System Update ====="



Stop-LenovoProcesses



$Result =
Invoke-LenovoUninstall



switch($Result)
{


0
{

Write-UninstallLog `
"Désinstallation terminée"



}


3010
{

Write-UninstallLog `
"Redémarrage requis"



exit 3010

}


default
{

Write-UninstallLog `
"Erreur désinstallation code $Result" `
"ERROR"



exit $Result

}


}



Start-Sleep `
-Seconds 5



Remove-LenovoRegistryConfiguration



if(
Test-LenovoSystemUpdateRemoved
)
{

Write-UninstallLog `
"Validation suppression OK"



exit 0

}
else
{

Write-UninstallLog `
"Validation suppression échouée" `
"ERROR"



exit 1

}


}
catch
{

Write-UninstallLog `
"Erreur générale : $_" `
"ERROR"



exit 1

}
