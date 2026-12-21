# Stagiairs LAB - Schijfruimte HV01 (graduaatsproef)
# Dit script LEEST alleen. Actie is OK of ALARM, Reden legt uit waarom.

# --- Instellingen ---
$ToegelatenServer = 'HV01'
$Schijven         = @('C:','V:')
$MinVrijGB        = 20

function Get-SchijfActie {
    if ($env:COMPUTERNAME -ne $ToegelatenServer) { return 'OK', "Niet van toepassing op $env:COMPUTERNAME" }
    $info = @(); $problemen = @()
    foreach ($s in $Schijven) {
        $d = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$s'" -ErrorAction Stop
        if (-not $d) { $problemen += "schijf $s niet gevonden"; continue }
        $vrij = [math]::Round($d.FreeSpace / 1GB, 1)
        $info += "$s $vrij GB vrij"
        if ($vrij -lt $MinVrijGB) { $problemen += "te weinig ruimte op $s ($vrij GB vrij)" }
    }
    $gepauzeerd = @(Get-VM -ErrorAction Stop | Where-Object { "$($_.State)" -like '*Critical' } | ForEach-Object Name)
    if ($gepauzeerd.Count -gt 0) { $problemen += "gepauzeerd door een schijffout: $($gepauzeerd -join ', ')" }
    if ($problemen.Count -gt 0) { return 'ALARM', ($problemen -join '; ') }
    return 'OK', ($info -join ', ')
}

try { $Actie, $Reden = Get-SchijfActie }
catch { $Actie = 'ALARM'; $Reden = "Controle mislukt: $($_.Exception.Message)" }
$Reden = ($Reden -replace '["\r\n]', ' ').Trim()
Write-Output "$(Get-Date -Format 'dd/MM/yyyy HH:mm') $env:COMPUTERNAME -> $Actie ($Reden)"

# --- Resultaat doorgeven aan de workflow ---
Start-Process -FilePath "$env:PWY_HOME\CLI.exe" -ArgumentList ("setVariable Actie ""$Actie""") -Wait
Start-Process -FilePath "$env:PWY_HOME\CLI.exe" -ArgumentList ("setVariable Reden ""$Reden""") -Wait
