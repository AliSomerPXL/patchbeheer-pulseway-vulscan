# 4. Automatisch patchen met Pulseway

Pulseway wordt door B1TS ook voor klanten gebruikt. Alles van deze oplossing staat daarom in een eigen map (**Automation Hub → User Defined → Stagiair**) en heeft de naam **"Stagiairs LAB"**. Objecten van klanten worden niet aangeraakt.

## De Pulseway-agent

| Toestel | Groep in Pulseway | Rol |
|---|---|---|
| HV01 | Stagiairs → B1TS → Hyper-V | Bewaking en de schijfwaarschuwing |
| DC01, RDS01, TEST-SRV01, TEST-SRV02 | Stagiairs → B1TS → VM's | Bewaking, patchen, workflows |
| VULSCAN01 | Stagiairs → B1TS → VM's | Bewaking en terminal (de scanner werkt zichzelf bij via RapidFire Tools) |

- De agent verbindt **alleen uitgaand** over HTTPS (443). Er is geen inkomende poort nodig.
- Op Windows: installatie als lokale beheerder, stil mogelijk. Op Ubuntu: het .deb-pakket met `dpkg -i`.
- De **patch-agent** komt pas op een toestel als er een patch-policy aan toegewezen wordt.
- Per toestel toont **Devices → OS Updates** welke updates ontbreken, zonder iets te installeren.
- **Remote Control** wordt opgenomen ("this screen is recorded"): een instelling van B1TS voor controle achteraf. Via de **terminal** krijg je een shell op het toestel, ook op Ubuntu zonder SSH.

## Patch-policies per ring

| Policy | Servers |
|---|---|
| Stagiairs LAB - Ring 1 - Test | TEST-SRV01, TEST-SRV02 |
| Stagiairs LAB - Ring 2 - RDS | RDS01 |
| Stagiairs LAB - Ring 3 - DC | DC01 |

| Instelling | Waarde | Waarom |
|---|---|---|
| Windows Update door gebruikers | Uit | Alleen Pulseway beslist |
| Drivers | Niet installeren | Drivers via Windows Update geven het vaakst problemen |
| Andere Microsoft-producten | Aan | Ook .NET wordt gepatcht |
| Feature updates | 365 dagen uitgesteld | Geen grote versie-upgrades zonder test |
| Schema | Geen | De workflow start de policy op het juiste moment |
| Herstart | Meteen als het nodig is | De herstart valt zo binnen het patchvenster |

De goedkeuring van updates (Critical en Important) volgt de globale regels van B1TS.

## Het controlescript

Elke 3 uur voert een workflow het script [StagiairsLAB-controle-voor-patchen.ps1](../scripts/StagiairsLAB-controle-voor-patchen.ps1) uit op de server. Het script **verandert niets** aan Windows: het kijkt en geeft één antwoord terug.

| Antwoord | Betekenis | Wat de workflow doet |
|---|---|---|
| **WACHT** | Niet het juiste moment: buiten het patchweekend, net opgestart, Windows nog bezig, of al gemeld | Niets |
| **PATCH** | Updates nodig en alles in orde | Start de patch-policy |
| **HERSTART** | Windows vraagt een herstart | Herstart na 5 minuten |
| **STOP** | Niet veilig: te weinig schijfruimte, te veel herstarts, of niet op tijd klaar | Mail met de reden |
| **KLAAR** | Geen updates en geen herstart meer nodig | Mail "volledig gepatcht" (één keer per weekend) |

De controles, in volgorde:

1. Staat de server op de lijst en zit hij in het domein? Anders **STOP**.
2. Is het het patchweekend van deze server? Anders **WACHT**.
3. Minstens 10 minuten opgestart? Anders **WACHT**.
4. Is Windows nog aan het installeren (installer of TiWorker bezig)? **WACHT**.
5. Staat er een herstart open? **HERSTART**. Na 6 herstarts in 24 uur: **STOP**, tegen een eindeloze lus.
6. Minstens 10 GB vrij op C:? Anders **STOP**.
7. Ontbreken er updates? **PATCH**. Defender-definities, versie-upgrades en optionele updates tellen niet mee.
8. Alles in orde: **KLAAR**. Het script onthoudt dat het gemeld is, zodat er geen dubbele mails komen.

![Het controlescript in Pulseway](../img/controlescript.jpg)

## Het patchweekend per ring

| Ring | Server | Mag beginnen |
|---|---|---|
| 1 | TEST-SRV01, TEST-SRV02 | vrijdag 18:00 |
| 2 | RDS01 | zaterdag 00:00 |
| 3 | DC01 | zaterdag 06:00 |

| Periode | Wat mag |
|---|---|
| Startuur van de ring – zondag 15:00 | Patchen en herstarten |
| Zondag 15:00 – 18:00 | Alleen nog herstarten |
| Zondag 18:00 – maandag 06:00 | Alleen melden: KLAAR, of één keer "nog niet klaar, werk dit af voor maandag" |
| Maandag 06:00 – vrijdag 18:00 | Niets |

De uren staan bovenaan in het script (`$StartNaUren`, `$GeenPatchVanaf`, `$GeenHerstartVanaf`, `$WeekendEinde`) en zijn per klant aan te passen.

## De workflows

| Workflow | Server | Schema |
|---|---|---|
| Stagiairs LAB - Automatisch patchen TEST-SRV01 | TEST-SRV01 | elke 3 uur vanaf 18:00 |
| Stagiairs LAB - Automatisch patchen TEST-SRV02 | TEST-SRV02 | elke 3 uur vanaf 18:00 |
| Stagiairs LAB - Automatisch patchen RDS01 | RDS01 | elke 3 uur vanaf 18:00 |
| Stagiairs LAB - Automatisch patchen DC01 | DC01 | elke 3 uur vanaf 18:00 |
| Stagiairs LAB - Melding schijfruimte HV01 | HV01 | elke 3 uur vanaf 17:00 |

Instellingen: trigger *Scheduled*, elke 3 uur, Europe/Brussels, verspreid over 1 uur, **Skip if offline** aan, context **Device** (alleen die ene server).

Stappen: script → PATCH? → patch-policy. Anders HERSTART? → herstart na 5 minuten. Anders: reden in het logboek → STOP? → mail. Anders KLAAR? → mail.

![Het schema](../img/workflow-schema.jpg)
![De volledige workflow](../img/workflow-volledig.jpg)
![De workflows staan op Active](../img/workflows-actief.jpg)

## De mails

| Wanneer | Tekst |
|---|---|
| KLAAR | "Het automatisch patchen van &lt;server&gt; (Ring x) is klaar. Je hoeft niets te doen. Resultaat: &lt;reden&gt;" |
| STOP | "Het automatisch patchen van &lt;server&gt; (Ring x) is gestopt. Los het probleem op, daarna gaat de workflow vanzelf verder. Reden: &lt;reden&gt;" |

De reden komt uit het script, bijvoorbeeld: *"Geen updates en geen herstart meer nodig. Windows-versie: 20348.6019. Dit weekend geïnstalleerd: KB5143584."*

## Bewaking van de schijfruimte

Een volle schijf op de Hyper-V-host legt alle VM's tegelijk stil. Een aparte workflow voert elke 3 uur [StagiairsLAB-schijfruimte-HV01.ps1](../scripts/StagiairsLAB-schijfruimte-HV01.ps1) uit en mailt als C: of V: minder dan 20 GB vrij heeft, of als een VM gepauzeerd is door een schijffout. Het script leest alleen.

![Het script voor de schijfruimte](../img/script-schijfruimte-hv01.jpg)
