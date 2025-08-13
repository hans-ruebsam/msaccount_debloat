# Bei Windows 11 System ohne Microsoft Konto die „Melde dich mit einem Microsoft-Konto an“-Hinweise dauerhaft ausschalten (sowohl pro Benutzer als auch systemweit)  

## Anleitung

1. Skript: `Disable-MSAccount-Nags.ps1`
2. PowerShell **als Administrator** öffnen.
3. Ausführen:

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
   .\Disable-MSAccount-Nags.ps1
   ```

4. Danach einmal **ab- und wieder anmelden** (oder neu starten).

### Hinweise

* Das Skript ändert keine Sicherheitsrichtlinien außer dem Unterdrücken von Hinweisen/Spotlight/Consumer-Features.
* Wenn man später doch ein Microsoft-Konto hinzufügen möchte, ist das weiterhin möglich – die Nags bleiben aber aus.

---

## Hier ist das **Rückgängig-Skript**, das alle Änderungen aus dem letzten Skript sauber entfernt (Werte/Policies werden gelöscht, damit Windows wieder seine Standardwerte nutzt)

**Anleitung**  

1. Skript: `Restore-MSAccount-Nags.ps1`
2. PowerShell **als Administrator** öffnen.
3. Ausführen:

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass -Force
   .\Restore-MSAccount-Nags.ps1
   ```

4. Danach einmal **ab- und wieder anmelden** (oder neu starten).
