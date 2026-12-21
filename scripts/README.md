# Scripts

Beide scripts draaien in Pulseway (Automation → Scripts) en worden door een workflow elke 3 uur uitgevoerd. Ze passen niets aan Windows aan. Er staan geen wachtwoorden of sleutels in.

| Script | Wat het doet |
|---|---|
| [StagiairsLAB-controle-voor-patchen.ps1](StagiairsLAB-controle-voor-patchen.ps1) | Bepaalt welke ene stap de workflow nu mag doen: WACHT, PATCH, HERSTART, STOP of KLAAR, en geeft de reden door. Uitleg in [4. Automatisch patchen](../docs/04-automatisch-patchen.md) |
| [StagiairsLAB-schijfruimte-HV01.ps1](StagiairsLAB-schijfruimte-HV01.ps1) | Geeft ALARM als C: of V: van de Hyper-V-host minder dan 20 GB vrij heeft, of als een VM gepauzeerd is door een schijffout |

## Aanpassen voor een klant

Bovenaan het controlescript:

| Variabele | Wat |
|---|---|
| `$StartNaUren` | Servernamen met het aantal uren na vrijdag 18:00 waarop ze mogen beginnen (= de ring) |
| `$ToegelatenDomein` | Het domein van de klant |
| `$GeenPatchVanaf`, `$GeenHerstartVanaf`, `$WeekendEinde` | Einde van het patchvenster, in uren na vrijdag 18:00 |
| `$MinVrijGB`, `$MaxHerstarts`, `$MinUptimeMinuten` | Grenzen: minimum vrije ruimte, maximum aantal herstarts, minimum tijd na het opstarten |

Test een aanpassing eerst met een kopie van het script zonder de twee regels die het resultaat aan Pulseway doorgeven (`CLI.exe setVariable`).

Pulseway zet bij het opslaan zelf drie regels `# Outputs` bovenaan het script. Die staan niet in deze bestanden.
