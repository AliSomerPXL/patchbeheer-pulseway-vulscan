# 8. Handleiding voor B1TS: automatisch patchen en wekelijks scannen

Voor wie: de technici van B1TS die de servers van een klant opvolgen met Pulseway en VulScan.
Doel: weten wat het systeem elke week zelf doet, wat elke mail betekent en wat je dan moet doen.

Deze handleiding hoort bij het labo `b1tslab.local`. Voor een echte klant pas je de namen, de servers en de uren aan (zie [9. Uitrol bij een klant](09-uitrol-bij-klanten.md)).

## 1. Wat gebeurt er vanzelf?

| Wanneer | Wat |
|---|---|
| Elke 3 uur | Pulseway voert per server een **controlescript** uit. Het script kijkt alleen en kiest één stap: wachten, patchen, herstarten, stoppen of "klaar" melden. |
| Vrijdag 18:00 | **Ring 1** (testservers) mag beginnen met patchen |
| Zaterdag 00:00 | **Ring 2** (RDS01) mag beginnen |
| Zaterdag 06:00 | **Ring 3** (DC01) mag beginnen |
| Zondag 15:00 | Geen nieuwe updates meer, alleen nog herstarten tot 18:00 |
| Zondag 18:00 | Alleen nog melden. Een server die niet klaar is, geeft één mail |
| Zondag 20:00 | **VulScan** scant alle servers |
| Maandag 07:00 | **Mail van VulScan**, alleen als er nog een ernstige kwetsbaarheid (CVSS 7 of hoger) is |
| Doordeweeks | Niets: geen updates en geen herstarts |

Elke 3 uur controleert Pulseway ook de **vrije schijfruimte op de Hyper-V-host**.

## 2. Wat betekent elke mail?

| Mail | Betekenis | Wat doe je? |
|---|---|---|
| "… is volledig gepatcht – je hoeft niets te doen" | Geen updates en geen herstart meer nodig | Niets. Eventueel even testen of aanmelden op de server werkt |
| "… alles in orde, er waren dit weekend geen nieuwe updates nodig" | De server was al bijgewerkt | Niets |
| "patchen gestopt op …" + reden | Het script vond het niet veilig om verder te gaan | Zie §3 |
| "nog niet klaar, werk dit af voor maandag" | Zondag 18:00 stond er nog een update of herstart open | Zelf de update afwerken of de herstart doen vóór maandag |
| Melding schijfruimte (Hyper-V-host) | Een schijf heeft minder dan 20 GB vrij, of een VM staat op pauze | **Dringend**: ruimte vrijmaken (zie §3) |
| Mail van VulScan (maandag) | Er is nog een ernstige kwetsbaarheid | Bevinding bekijken in VulScan en beslissen: patchen, instellen of risico aanvaarden |
| **Geen mail van een server** | De workflow liep niet, de server was offline of de mail kwam niet aan | **Zelf kijken** in Pulseway → Automation → Workflow Activity |

**Regel: geen mail is geen goed nieuws.** Je verwacht na elk weekend per server een mail.

## 3. Problemen oplossen

| Reden in de STOP-mail | Oorzaak | Oplossing |
|---|---|---|
| Te weinig schijfruimte op C: | Minder dan 10 GB vrij | Ruimte vrijmaken (bv. Schijfopruiming, oude bestanden). De volgende run gaat vanzelf verder |
| Al … keer herstart in 24 uur | Een update blijft een herstart vragen | Kijk in Windows Update op de server welke update vastzit. Eventueel de update verbergen |
| Updates zoeken is niet goed gelukt | Windows Update antwoordde niet | Herstart de dienst Windows Update of de server, de volgende run probeert opnieuw |
| Server staat niet op de lijst | Het script draait op een server die er niet bij hoort | Toestel van de workflow controleren |
| Controle mislukt | Onverwachte fout in het script | Uitvoer bekijken in Workflow Activity → de run → stap "Run Script" |

**Schijf van de Hyper-V-host vol:** kijk eerst naar **checkpoints** (die groeien bij elke update) en naar de schijf van de VulScan-VM. Een VM op "Paused-Critical" start pas weer als er ruimte is.

## 4. Waar zie je wat er gebeurd is?

| Vraag | Waar in Pulseway of VulScan |
|---|---|
| Welke stap koos de workflow? | Pulseway → Automation → **Workflow Activity** → klik op de run |
| Welke updates zijn geïnstalleerd? | Pulseway → Patch Management → **History** (let op: daar staat "manually started", ook als de workflow het startte) |
| Ontbreken er nog updates? | Pulseway → Devices → server → **OS Updates** |
| Zijn er nog kwetsbaarheden? | VulScan → Scan Results van de scan van zondag |

## 5. Iets aanpassen

| Wat | Hoe |
|---|---|
| **Patchen pauzeren** (bv. een belangrijke week bij de klant) | Workflow openen → tabblad Details → **Active uitzetten** → Save. Vergeet hem daarna niet terug aan te zetten |
| **Andere uren** | In het controlescript de waarden `$StartNaUren` (per server) en `$GeenPatchVanaf`, `$GeenHerstartVanaf`, `$WeekendEinde` aanpassen. Eerst testen op een testserver |
| **Een server toevoegen** | De servernaam met zijn startuur toevoegen aan `$StartNaUren`, een workflow maken voor die server (context **Device**, nooit "All Systems") en de juiste patch-policy toewijzen |
| **Een ander mailadres** | In de workflow de stappen "Send Email" aanpassen |

Pas nooit iets aan tijdens een patchweekend.

## 6. Veilig werken

- Pulseway wordt gedeeld met andere klanten. Werk alleen in je eigen map en met je eigen policies. Een nieuwe workflow staat standaard op **alle toestellen**: zet de context altijd op één toestel of één groep.
- Het scanaccount van VulScan heeft adminrechten op de servers. Je kunt er niet mee aanmelden op de server, ook niet via RDP. Wijzig dat niet.
- Een checkpoint is **geen back-up**: het staat op dezelfde server.
- Laat de klant weten wanneer er gepatcht en herstart wordt (zie §7).

## 7. Tekst om de klant en de gebruikers te informeren

> **Onderhoud van uw servers**
>
> Om uw systemen veilig te houden, installeren wij elk weekend automatisch de beveiligingsupdates van Microsoft. Dat gebeurt tussen **vrijdag 18:00 en zondag 18:00**. De servers kunnen in die periode een paar keer herstarten. Sla uw werk daarom op en meld u af voor het weekend.
>
> Waarom? De meeste aanvallen, zoals ransomware, misbruiken lekken waarvoor al een update bestaat. Wie snel bijwerkt, sluit die deur.
>
> Merkt u op maandag iets vreemds, zoals een programma dat niet start? Meld het meteen aan B1TS.
