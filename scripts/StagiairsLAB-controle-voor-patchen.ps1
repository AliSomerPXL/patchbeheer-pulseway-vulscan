# Stagiairs LAB - Controle voor patchen (graduaatsproef)
# Dit script verandert niets aan Windows. Het bewaart enkel een klein bestand ($MeldBestand)
# om te onthouden wat dit weekend al gemeld is.
# Het bepaalt welke ene stap de workflow nu mag doen:
#   WACHT    = niets doen (buiten het patchweekend, net opgestart, Windows nog bezig of al gemeld)
#   HERSTART = er staat een herstart open en Windows is klaar met installeren
#   STOP     = niet veilig of niet op tijd klaar, een technicus moet kijken
#   PATCH    = er zijn updates nodig en alles is in orde, de patch-policy mag starten
#   KLAAR    = geen updates en geen herstart meer nodig (1 keer per weekend gemeld)
#
# Patchweekend, gerekend vanaf vrijdag 18:00:
#   startuur van de ring .. zondag 15:00  patchen en herstarten
#   zondag 15:00 .. zondag 18:00          alleen nog herstarten, geen nieuwe patches
#   zondag 18:00 .. maandag 06:00         alleen melden (KLAAR of "nog niet klaar")
#   maandag 06:00 .. vrijdag 18:00        niets doen

# --- Instellingen ---
$StartNaUren = @{          # uren na vrijdag 18:00 dat de server mag beginnen (= de ring)
    'TEST-SRV01' = 0       # Ring 1: vrijdag 18:00
    'TEST-SRV02' = 0       # Ring 1: vrijdag 18:00
    'RDS01'      = 6       # Ring 2: zaterdag 00:00
    'DC01'       = 12      # Ring 3: zaterdag 06:00
}
$ToegelatenDomein  = 'b1tslab.local'
$GeenPatchVanaf    = 45     # zondag 15:00: geen nieuwe patches meer
$GeenHerstartVanaf = 48     # zondag 18:00: geen herstarts meer
$WeekendEinde      = 60     # maandag 06:00: einde van het patchweekend
$MinVrijGB         = 10
$MaxHerstarts      = 6      # per 24 uur, tegen een eindeloze lus
$MinUptimeMinuten  = 10
$MeldBestand       = 'C:\ProgramData\StagiairsLAB\laatste-melding.txt'

$Nu = Get-Date

function Get-PatchActie {
    # 1. Alleen op de eigen labservers
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    if (-not $StartNaUren.ContainsKey($env:COMPUTERNAME) -or $cs.Domain -ne $ToegelatenDomein) {
        return 'STOP', "Server $env:COMPUTERNAME staat niet op de lijst van het labo"
    }

    # 2. Alleen tijdens het eigen deel van het patchweekend
    $terug = ([int]$Nu.DayOfWeek - [int][DayOfWeek]::Friday + 7) % 7
    $start = $Nu.Date.AddDays(-$terug).AddHours(18)
    if ($start -gt $Nu) { $start = $start.AddDays(-7) }
    $uren    = ($Nu - $start).TotalHours
    $weekend = $start.ToString('yyyy-MM-dd')
    $eigenStart = $StartNaUren[$env:COMPUTERNAME]
    if ($uren -lt $eigenStart -or $uren -ge $WeekendEinde) {
        return 'WACHT', "Buiten het patchweekend van deze server (start $($start.AddHours($eigenStart).ToString('ddd HH:mm')))"
    }
    $nietKlaar = "$weekend|NIET-KLAAR"

    # 3. Net opgestart? Dan eerst laten uitrusten
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    $uptime = [math]::Round(($Nu - $os.LastBootUpTime).TotalMinutes)
    if ($uptime -lt $MinUptimeMinuten) { return 'WACHT', "Pas $uptime minuten opgestart" }

    # 4. Is Windows nog aan het installeren?
    $installer = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateInstaller()
    if ($installer.IsBusy) { return 'WACHT', 'Windows Update is bezig met installeren' }
    $vorige = (Get-Process TiWorker -ErrorAction SilentlyContinue | Measure-Object CPU -Sum).Sum
    for ($i = 1; $i -le 4; $i++) {
        Start-Sleep -Seconds 30
        $nu2 = (Get-Process TiWorker -ErrorAction SilentlyContinue | Measure-Object CPU -Sum).Sum
        if (($nu2 - $vorige) -gt 1) { return 'WACHT', 'Windows is nog updates aan het verwerken (TiWorker actief)' }
        $vorige = $nu2
    }

    $alGemeld = if (Test-Path $MeldBestand) { (Get-Content $MeldBestand -Raw).Trim() } else { '' }

    # 5. Staat er een herstart open?
    $redenen = @()
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') { $redenen += 'CBS' }
    if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { $redenen += 'Windows Update' }
    if ($installer.RebootRequiredBeforeInstallation) { $redenen += 'installer' }
    if ($redenen.Count -gt 0) {
        if ($uren -ge $GeenHerstartVanaf) {
            if ($alGemeld -eq $nietKlaar) { return 'WACHT', 'Nog niet klaar, dit is al gemeld' }
            return 'STOP', 'Nog niet klaar: er staat nog een herstart open. Werk dit af voor maandag.', $nietKlaar
        }
        $starts = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; ProviderName = 'EventLog'; Id = 6005; StartTime = $Nu.AddHours(-24) } -ErrorAction SilentlyContinue).Count
        if ($starts -ge $MaxHerstarts) { return 'STOP', "Al $starts keer herstart in 24 uur en er staat nog een herstart open" }
        return 'HERSTART', "Herstart nodig volgens: $($redenen -join ', ')"
    }

    # 6. Genoeg schijfruimte?
    $vrij = [math]::Round((Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'" -ErrorAction Stop).FreeSpace / 1GB, 1)
    if ($vrij -lt $MinVrijGB) { return 'STOP', "Te weinig schijfruimte: $vrij GB vrij op C:" }

    # 7. Zijn er nog updates nodig? (alleen zoeken; dagelijkse Defender-definities, upgrades en optionele updates tellen niet mee)
    $zoek = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher().Search("IsInstalled=0 and IsHidden=0 and Type='Software' and BrowseOnly=0")
    if ($zoek.ResultCode -ne 2) { return 'STOP', "Updates zoeken is niet goed gelukt (code $($zoek.ResultCode))" }
    $nietMeetellen = @('e0789628-ce08-4437-be74-2495b842f43b','3689bdc8-b205-4af4-8d4a-a63924c5e9d5')   # definities, upgrades
    $nodig = @($zoek.Updates | Where-Object { -not (@($_.Categories | ForEach-Object CategoryID) | Where-Object { $nietMeetellen -contains $_ }) })
    if ($nodig.Count -gt 0) {
        if ($uren -ge $GeenPatchVanaf) {
            if ($alGemeld -eq $nietKlaar) { return 'WACHT', 'Nog niet klaar, dit is al gemeld' }
            return 'STOP', "Nog niet klaar: nog $($nodig.Count) update(s) nodig. Werk dit af voor maandag.", $nietKlaar
        }
        return 'PATCH', "$($nodig.Count) update(s) nodig, $vrij GB vrij, geen herstart open"
    }

    # 8. Alles geinstalleerd. Al gemeld dit weekend?
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $versie = "$($cv.CurrentBuild).$($cv.UBR)"
    $hotfixes = @(Get-HotFix -ErrorAction Stop)
    $handtekening = "$weekend|$versie|" + (($hotfixes | ForEach-Object HotFixID | Sort-Object -Unique) -join ',')
    if ($alGemeld -eq $handtekening) { return 'WACHT', "Volledig gepatcht (versie $versie), dit is al gemeld" }

    $laatste = $hotfixes | Where-Object InstalledOn | Sort-Object InstalledOn | Select-Object -Last 1
    $nieuw = $laatste -and $laatste.InstalledOn -ge $start.Date
    if ($nieuw) {
        $kbs = ($hotfixes | Where-Object { $_.InstalledOn -and $_.InstalledOn.Date -eq $laatste.InstalledOn.Date } | ForEach-Object HotFixID | Sort-Object -Unique) -join ', '
        $tekst = "Geen updates en geen herstart meer nodig. Windows-versie: $versie. Dit weekend geinstalleerd: $kbs."
    } else {
        $tekst = "Alles in orde. Er waren dit weekend geen nieuwe Windows-updates nodig. Windows-versie: $versie."
    }
    return 'KLAAR', $tekst, $handtekening
}

$Handtekening = $null
try { $Actie, $Reden, $Handtekening = Get-PatchActie }
catch { $Actie = 'STOP'; $Reden = "Controle mislukt: $($_.Exception.Message)" }
$Reden = ($Reden -replace '["\r\n]', ' ').Trim()
Write-Output "$($Nu.ToString('dd/MM/yyyy HH:mm')) $env:COMPUTERNAME -> $Actie ($Reden)"

# --- Resultaat doorgeven aan de workflow ---
Start-Process -FilePath "$env:PWY_HOME\CLI.exe" -ArgumentList ("setVariable Actie ""$Actie""") -Wait
Start-Process -FilePath "$env:PWY_HOME\CLI.exe" -ArgumentList ("setVariable Reden ""$Reden""") -Wait

# --- Pas daarna onthouden wat dit weekend gemeld is ---
if ($Handtekening) {
    New-Item -ItemType Directory -Path (Split-Path $MeldBestand) -Force | Out-Null
    Set-Content -Path $MeldBestand -Value $Handtekening
}
