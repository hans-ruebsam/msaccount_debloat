<# 
  Disable-MSAccount-Nags.ps1
  Deaktiviert:
   - „Microsoft-Konto-Empfehlungen“ / „Geräteeinrichtung abschließen“
   - Windows-Spotlight-/Consumer-Tipps
   - Restliche OOBE/Privacy-Experience-Nags
  Gilt für aktuellen Benutzer + systemweit, wo möglich.
#>

# ------ Hilfsfunktionen ------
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

function Set-Reg($Path, $Name, $Type, $Value) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -PropertyType $Type -Value $Value -Force | Out-Null
    Write-Host "OK: $Path -> $Name=$Value"
}

Ensure-Admin

Write-Host "`n== Benutzerweite Einstellungen (HKCU) =="

# 1) Kontoeinrichtungs-/SCOOBE-Hinweise aus
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement" "ScoobeSystemSettingEnabled" DWord 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Shell\OEM" "SkipUserOOBE" DWord 1
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\Shell\OEM" "SkipDeviceOOBE" DWord 1

# 2) Tipps/Suggested content (Start, Lockscreen, Systemhinweise) aus
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SubscribedContent-338388Enabled" DWord 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SubscribedContent-338389Enabled" DWord 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SubscribedContent-353694Enabled" DWord 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SoftLandingEnabled" DWord 0

# 3) Willkommensseite / Tipps nach Updates aus
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SubscribedContent-310093Enabled" DWord 0
Set-Reg "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" "SubscribedContent-338393Enabled" DWord 0

Write-Host "`n== Systemweite Richtlinien (HKLM\Policies) =="

# 4) Privacy Experience (OOBE) aus
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\OOBE" "DisablePrivacyExperience" DWord 1

# 5) Consumer-/Spotlight-Features und SoftLanding (Finish setup) aus
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableConsumerFeatures" DWord 1
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableSoftLanding" DWord 1
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent" "DisableWindowsSpotlightFeatures" DWord 1

# 6) Optional (Accounts-Nudges weiter dämpfen – schadet nicht)
Set-Reg "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" "NoConnectedUser" DWord 1

Write-Host "`n== Optional: Gleiches für alle bestehenden lokalen Profile anwenden =="
# Hinweis: Dieser Block wendet die HKCU-ContentDeliveryManager-Flags auch auf existierende User an.
# (Übersprungen für Default-Profil, um keine Sperren zu verursachen.)
$targets = Get-ChildItem "HKU:\" | Where-Object { $_.Name -notmatch "^HKEY_USERS\\.(DEFAULT|S-1-5-18|S-1-5-19|S-1-5-20)$" }
foreach ($hku in $targets) {
    try {
        $base = "$($hku.Name)\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
        if (-not (Test-Path "Registry::$base")) { New-Item -Path "Registry::$base" -Force | Out-Null }
        New-ItemProperty -Path "Registry::$base" -Name "SoftLandingEnabled" -PropertyType DWord -Value 0 -Force | Out-Null
        New-ItemProperty -Path "Registry::$base" -Name "SubscribedContent-338388Enabled" -PropertyType DWord -Value 0 -Force | Out-Null
        New-ItemProperty -Path "Registry::$base" -Name "SubscribedContent-338389Enabled" -PropertyType DWord -Value 0 -Force | Out-Null
        New-ItemProperty -Path "Registry::$base" -Name "SubscribedContent-353694Enabled" -PropertyType DWord -Value 0 -Force | Out-Null
        Write-Host "  Profil aktualisiert: $($hku.Name)"
    }
    catch { Write-Host "  Hinweis: Konnte $($hku.Name) nicht anpassen ($($_.Exception.Message))" }
}

Write-Host "`nFertig. Bitte einmal ab- und wieder anmelden oder neu starten."
Write-Host "Falls du Windows Pro nutzt, kannst du in gpedit.msc zusätzlich setzen:"
Write-Host "  System → OOBE → 'Benachrichtigung »Geräteeinrichtung abschließen« nicht anzeigen' = Aktiviert"
Write-Host "  System → Anmelden → 'Anzeige von Kontoerstellungsaufforderungen bei der Anmeldung ausschalten' = Aktiviert"
