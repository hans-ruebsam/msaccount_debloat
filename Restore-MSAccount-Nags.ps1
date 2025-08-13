<#
  Restore-MSAccount-Nags.ps1
  Macht die Änderungen von "Disable-MSAccount-Nags.ps1" rückgängig:
   - Löscht die gesetzten HKCU/HKLM-Policy- und Feature-Flags
   - Entfernt die Einstellungen auch aus bestehenden Benutzerhives (HKU)
  Hinweis: Es werden Werte gelöscht, damit Windows die Standardwerte wieder herstellt.
#>

function Ensure-Admin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    $pr = New-Object Security.Principal.WindowsPrincipal($id)
    if (-not $pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host "Starte erhöht neu..."
        $psi = New-Object System.Diagnostics.ProcessStartInfo "powershell"
        $psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`""
        $psi.Verb = "runas"
        [Diagnostics.Process]::Start($psi) | Out-Null
        exit
    }
}

function Remove-RegValue {
    param([string]$Path, [string]$Name)
    try {
        if (Test-Path $Path) {
            $exists = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
            if ($null -ne $exists) {
                Remove-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
                Write-Host "Entfernt: $Path -> $Name"
            }
            else {
                Write-Host "Nicht vorhanden: $Path -> $Name"
            }
        }
        else {
            Write-Host "Pfad existiert nicht: $Path"
        }
    }
    catch { Write-Host "Fehler beim Entfernen $Path\$Name: $($_.Exception.Message)" }
}

Ensure-Admin

Write-Host "`n== HKCU: Benutzerbezogene Werte wiederherstellen =="

# Kontoeinrichtungs-/SCOOBE-Hinweise
Remove-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement" "ScoobeSystemSettingEnabled"
Remove-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Shell\OEM" "SkipUserOOBE"
Remove-RegValue "HKCU:\Software\Microsoft\Windows\CurrentVersion\Shell\OEM" "SkipDeviceOOBE"

# ContentDeliveryManager / Tipps & Spotlight-Flags
$cdm = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
Remove-RegValue $cdm "SubscribedContent-338388Enabled"
Remove-RegValue $cdm "SubscribedContent-338389Enabled"
Remove-RegValue $cdm "SubscribedContent-353694Enabled"
Remove-RegValue $cdm "SubscribedContent-310093Enabled"
Remove-RegValue $cdm "SubscribedContent-338393Enabled"
Remove-RegValue $cdm "SoftLandingEnabled"

Write-Host "`n== HKLM\Policies: Systemweite Policies zurücksetzen (Not Configured) =="

# OOBE/Privacy
Remove-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE" "DisablePrivacyExperience"

# CloudContent (Consumer/Spotlight/SoftLanding)
Remove-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableConsumerFeatures"
Remove-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableSoftLanding"
Remove-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableWindowsSpotlightFeatures"

# System (Connected User)
Remove-RegValue "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" "NoConnectedUser"

Write-Host "`n== Optional: Gleiches für alle bestehenden Benutzerhives (HKU) =="

$targets = Get-ChildItem "HKU:\" | Where-Object { $_.Name -notmatch "^HKEY_USERS\\.(DEFAULT|S-1-5-18|S-1-5-19|S-1-5-20)$" }
foreach ($hku in $targets) {
    try {
        $baseOEM = "Registry::$($hku.Name)\Software\Microsoft\Windows\CurrentVersion\Shell\OEM"
        Remove-RegValue $baseOEM "SkipUserOOBE"
        Remove-RegValue $baseOEM "SkipDeviceOOBE"

        $baseCDM = "Registry::$($hku.Name)\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        Remove-RegValue $baseCDM "SubscribedContent-338388Enabled"
        Remove-RegValue $baseCDM "SubscribedContent-338389Enabled"
        Remove-RegValue $baseCDM "SubscribedContent-353694Enabled"
        Remove-RegValue $baseCDM "SubscribedContent-310093Enabled"
        Remove-RegValue $baseCDM "SubscribedContent-338393Enabled"
        Remove-RegValue $baseCDM "SoftLandingEnabled"

        $upe = "Registry::$($hku.Name)\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement"
        Remove-RegValue $upe "ScoobeSystemSettingEnabled"

        Write-Host "Profil geprüft: $($hku.Name)"
    }
    catch { Write-Host "Hinweis: Konnte $($hku.Name) nicht vollständig bereinigen ($($_.Exception.Message))" }
}

Write-Host "`nFertig. Bitte einmal abmelden/neu starten."
Write-Host "Falls du Gruppenrichtlinien geändert hattest (Windows Pro):"
Write-Host "  gpedit.msc → stelle die betreffenden Richtlinien wieder auf 'Nicht konfiguriert'."
Write-Host "    System → OOBE → 'Benachrichtigung »Geräteeinrichtung abschließen« nicht anzeigen'"
Write-Host "    System → Anmelden → 'Anzeige von Kontoerstellungsaufforderungen bei der Anmeldung ausschalten'"
