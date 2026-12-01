<#
.SYNOPSIS
    Module Lenovo BitLocker Management

.DESCRIPTION
    Gestion BitLocker avant mise à jour BIOS Lenovo.

    Fonctionnalités :
    - Détection BitLocker
    - Vérification TPM
    - Suspension protection
    - Reprise protection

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



#region Vérification BitLocker


function Test-BitLockerAvailable
{

try
{

    $Command =
    Get-Command `
    Get-BitLockerVolume `
    -ErrorAction SilentlyContinue


    if($Command)
    {

        Write-LenovoLog `
        "Module BitLocker disponible"


        return $true

    }
    else
    {

        Write-LenovoLog `
        "Cmdlet BitLocker absente" `
        "WARNING"


        return $false

    }

}
catch
{

    Write-LenovoLog `
    "Erreur vérification BitLocker : $_" `
    "WARNING"


    return $false

}

}



#endregion



#region Informations BitLocker


function Get-LenovoBitLockerStatus
{

try
{


    Write-LenovoLog `
    "Collecte état BitLocker"



    $Volumes =
    Get-BitLockerVolume



    $Result = @()



    foreach($Volume in $Volumes)
    {


        $Object =
        [PSCustomObject]@{


            MountPoint =
            $Volume.MountPoint


            VolumeStatus =
            $Volume.VolumeStatus


            EncryptionPercentage =
            $Volume.EncryptionPercentage


            ProtectionStatus =
            $Volume.ProtectionStatus


            LockStatus =
            $Volume.LockStatus


            EncryptionMethod =
            $Volume.EncryptionMethod


        }



        Write-LenovoLog `
        (
        "Volume {0} Protection={1} Encryption={2}%" -f
        $Object.MountPoint,
        $Object.ProtectionStatus,
        $Object.EncryptionPercentage
        )



        $Result += $Object

    }



    return $Result


}
catch
{

    Write-LenovoLog `
    "Erreur récupération BitLocker : $_" `
    "ERROR"


    return $null

}

}



#endregion



#region Protection active


function Test-BitLockerProtectionEnabled
{

try
{


    $Volumes =
    Get-BitLockerVolume



    foreach($Volume in $Volumes)
    {


        if(
            $Volume.MountPoint -eq "C:"
        )
        {


            if(
                $Volume.ProtectionStatus -eq 1
            )
            {

                Write-LenovoLog `
                "Protection BitLocker active sur C:"


                return $true

            }
            else
            {

                Write-LenovoLog `
                "Protection BitLocker déjà suspendue"



                return $false

            }

        }

    }


    Write-LenovoLog `
    "Aucun volume système BitLocker trouvé"


    return $false


}
catch
{

    Write-LenovoLog `
    "Erreur contrôle protection BitLocker : $_" `
    "WARNING"


    return $false

}

}



#endregion



#region Suspension BitLocker


function Suspend-LenovoBitLocker
{

param(

    [int]
    $RebootCount = 1

)



try
{


    if(
        !(Test-BitLockerProtectionEnabled)
    )
    {

        Write-LenovoLog `
        "Aucune suspension BitLocker nécessaire"


        return $true

    }



    Write-LenovoLog `
    "Suspension BitLocker pour mise à jour BIOS"



    Suspend-BitLocker `
    -MountPoint "C:" `
    -RebootCount $RebootCount `
    -ErrorAction Stop



    Start-Sleep `
    -Seconds 5



    $Check =
    Get-BitLockerVolume `
    -MountPoint "C:"



    if(
        $Check.ProtectionStatus -eq 0
    )
    {

        Write-LenovoLog `
        "BitLocker suspendu avec succès"



        return $true

    }
    else
    {

        Write-LenovoLog `
        "Échec suspension BitLocker" `
        "ERROR"


        return $false

    }


}
catch
{

    Write-LenovoLog `
    "Erreur suspension BitLocker : $_" `
    "ERROR"


    return $false

}

}



#endregion



#region Reprise


function Resume-LenovoBitLocker
{

try
{


    Write-LenovoLog `
    "Tentative reprise BitLocker"



    Resume-BitLocker `
    -MountPoint "C:" `
    -ErrorAction Stop



    Write-LenovoLog `
    "BitLocker réactivé"



    return $true


}
catch
{

    Write-LenovoLog `
    "Impossible de reprendre BitLocker : $_" `
    "WARNING"


    return $false

}

}



#endregion



#region TPM


function Test-TpmStatus
{

try
{


    $TPM =
    Get-Tpm



    Write-LenovoLog `
    (
    "TPM Present={0} Ready={1} Enabled={2}" -f
    $TPM.TpmPresent,
    $TPM.TpmReady,
    $TPM.TpmEnabled
    )



    if(
        $TPM.TpmPresent -and
        $TPM.TpmReady
    )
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

    Write-LenovoLog `
    "Impossible vérifier TPM : $_" `
    "WARNING"


    return $false

}

}



#endregion



#region Validation avant BIOS


function Test-LenovoBIOSBitLockerReady
{

$Result = $true



Write-LenovoLog `
"Validation BitLocker avant BIOS"



if(
    !(Test-TpmStatus)
)
{

    Write-LenovoLog `
    "TPM non disponible ou non prêt" `
    "WARNING"

}



if(
    Test-BitLockerProtectionEnabled
)
{

    Write-LenovoLog `
    "BitLocker actif, suspension requise"

}
else
{

    Write-LenovoLog `
    "BitLocker déjà suspendu ou absent"

}



return $Result

}



#endregion



#region Export


Export-ModuleMember `
-Function `

Test-BitLockerAvailable,

Get-LenovoBitLockerStatus,

Test-BitLockerProtectionEnabled,

Suspend-LenovoBitLocker,

Resume-LenovoBitLocker,

Test-TpmStatus,

Test-LenovoBIOSBitLockerReady


#endregion
