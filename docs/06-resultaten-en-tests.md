# 6. Resultaten en tests

## Voor- en nameting van de eerste patchronde (9 – 10/12/2026)

Dezelfde scan (Standard, met het scanaccount) op dezelfde 4 servers, vóór en na de eerste patchronde. In die ronde werkte Pulseway de grote achterstand weg, in drie ringen. De ringen werden toen nog handmatig gestart in Pulseway. Daarna nam de automatische workflow het over: zie het eerste automatische patchweekend verderop.

| Ernst | Vóór | Na | Verschil |
|---|---|---|---|
| Kritiek | 21 | **0** | −21 |
| Hoog | 27 | 5 | −22 |
| Middel | 6 | 6 | 0 |
| Laag | 10 | 8 | −2 |
| **Totaal** | **64** | **19** | **−45 (−70 %)** |

| Server | Vóór | Na |
|---|---|---|
| TEST-SRV01 (Server 2019) | 44 (21 kritiek) | **3** (0 kritiek) |
| TEST-SRV02 (Server 2022) | 5 | 4 |
| RDS01 (Server 2022) | 8 | 6 |
| DC01 (Server 2022) | 7 | 6 |

Op TEST-SRV01 verdwenen 38 ontbrekende Windows- en .NET-updates, met een CVSS tot 9,9. Op de Server 2022-machines is het verschil in VulScan klein, omdat VulScan de ontbrekende updates op die versie in mijn test niet zag (zie [5. Wekelijks scannen](05-wekelijks-scannen.md)). Daar komt het bewijs uit Pulseway: ze gingen van een build van maart 2022 naar de update van december 2026.

![Vóór: TEST-SRV01](../img/vulscan-voor-test-srv01.jpg)
![Na: TEST-SRV01](../img/vulscan-na-test-srv01.jpg)
![Na: alle servers](../img/vulscan-na-alle-servers.jpg)

![Ring 1 klaar](../img/pulseway-ring1-klaar.png)
![Ring 2 klaar](../img/pulseway-ring2-rds01-klaar.png)
![Ring 3 klaar](../img/pulseway-ring3-dc01-klaar.png)
![Geschiedenis van de patchrondes](../img/pulseway-history.png)

### Wat overblijft

Geen enkele resterende bevinding is nog een ontbrekende update. Het zijn instellingen of aanvaarde risico's:

| Bevinding | Aanpak |
|---|---|
| Windows IExpress (CVE-2018-0598) | Risico aanvaarden: vraagt dat iemand een vals bestand op de server uitvoert |
| HID via USB (CVE-2011-0638) | Risico aanvaarden: vraagt fysieke toegang met een USB-toestel |
| Knipprogramma (CVE-2023-28303) | Instellen: bijwerken of verwijderen |
| TCP timestamps | Instellen: `netsh int tcp set global timestamps=disabled` |
| DNS cache snooping (DC01) | Instellen of aanvaarden: alleen vanuit het interne netwerk |
| TLS 1.0/1.1 en zwakke DHE (RDS01) | Instellen: oude protocollen en zwakke ciphers uitzetten |

## De eerste automatische run (TEST-SRV02, 17/12/2026)

| Uur | Wat |
|---|---|
| 19:00 | De workflow startte vanzelf. Het script koos **PATCH** |
| 19:03 | De patch-policy begon |
| 19:42 | KB5143584 en een Defender-update geïnstalleerd. De server herstartte vanzelf |
| 22:00 | Volgende run: **KLAAR** |
| 22:04 | Mail "volledig gepatcht" ontvangen |
| 01:00, 04:00, 07:00 | **WACHT**: al gemeld, geen dubbele mail |

![De workflow startte om 19:00](../img/workflow-gestart-19u.jpg)
![De workflow koos PATCH](../img/workflow-koos-patch.jpg)
![TEST-SRV02 installeert](../img/test-srv02-installeert.jpg)
![Geïnstalleerd en herstart](../img/test-srv02-geinstalleerd-en-herstart.jpg)
![Twee runs: 19:00 en 22:00](../img/workflow-twee-runs.jpg)

## Eerste volledig automatische patchweekend (18 – 21/12/2026)

Alle vier de servers werden zonder enige tussenkomst gepatcht, elk in zijn eigen ring, en meldden zelf dat ze klaar waren.

| Ring | Server | Mag beginnen | Mail "volledig gepatcht" | Resultaat |
|---|---|---|---|---|
| 1 | TEST-SRV02 | vr 18/12, 18:00 | vr 18/12, 19:04 | Alles in orde: al bijgewerkt, geen nieuwe updates nodig (build 20348.6019) |
| 1 | TEST-SRV01 | vr 18/12, 18:00 | vr 18/12, 22:04 | **KB5143582** geïnstalleerd en herstart (build 17763.9625) |
| 2 | RDS01 | za 19/12, 00:00 | za 19/12, 04:04 | **KB5143584** geïnstalleerd en herstart (build 20348.6019) |
| 3 | DC01 | za 19/12, 06:00 | za 19/12, 10:05 | **KB5143584** geïnstalleerd en herstart (build 20348.6019) |

- De ringen liepen in de juiste volgorde: testservers op vrijdagavond, RDS01 in de nacht, DC01 als laatste op zaterdagochtend.
- Elke server was ruim vóór zondag klaar. Doordeweeks werd er niets geïnstalleerd of herstart.
- Elke server stuurde **één** mail "volledig gepatcht". Daarna antwoordde het script WACHT ("al gemeld").

![Mail TEST-SRV02](../img/mail-klaar-test-srv02.png)
![Mail TEST-SRV01](../img/mail-klaar-test-srv01.png)
![Mail RDS01](../img/mail-klaar-rds01.png)
![Mail DC01](../img/mail-klaar-dc01.png)

## Eerste wekelijkse scan (zondag 20/12, 20:00) en mail (maandag 21/12, 07:02)

De mail van maandag toont alleen bevindingen met CVSS 7 of hoger:

| Bevinding | CVSS | Servers | Aanpak |
|---|---|---|---|
| Windows IExpress (CVE-2018-0598) | 7,8 (hoog) | alle 4 | Risico aanvaarden |
| D(HE)ater, Diffie-Hellman in TLS | 7,5 (hoog) | RDS01 | Instellen: zwakke DHE-ciphers uitzetten |

Dat zijn precies de 5 hoge bevindingen die na het patchen van 10/12 al overbleven. Er kwamen **geen nieuwe** ernstige bevindingen bij, en er zijn nog altijd **0 kritieke**. Beide resterende bevindingen zijn instellingen of een aanvaard risico, geen ontbrekende updates.

![Mail van VulScan op maandag](../img/mail-vulscan-maandag.png)

## Op tijd gepatcht

| Updates | Uitgebracht | Op de servers | Termijn |
|---|---|---|---|
| Patch Tuesday december (o.a. KB5133464, KB5134640) | 08/12/2026 | 09 – 10/12/2026 | 1 – 2 dagen |
| Nieuwe cumulatieve updates (KB5143582, KB5143584) | 10/12/2026 | 17 – 19/12/2026, **automatisch** | 7 – 9 dagen |

Alles staat ruim binnen de termijn van 14 dagen voor kritieke updates.

## Tests van het controlescript

| Test | Hoe | Resultaat |
|---|---|---|
| Uitkomst KLAAR en geen dubbele mail | Testkopie op TEST-SRV01 en TEST-SRV02 | KLAAR, daarna WACHT "al gemeld" ✅ |
| Patchweekend, 20 situaties | Gespeelde tijden en antwoorden van Windows | 20/20 juist ✅ |
| Patchweekend op de echte servers | Testkopie op de 4 servers: 7 momenten × met en zonder openstaande update | **56/56 juist** ✅ |
| Elke ring op zijn eigen uur | Idem | Testservers vrijdag 18:00, RDS01 zaterdag 00:00, DC01 zaterdag 06:00 ✅ |
| Geen patches doordeweeks | Idem, vrijdag overdag en maandag | WACHT ✅ |
| Server die niet op de lijst staat | Valse servernaam | STOP ✅ |
| Niets geïnstalleerd tijdens de test | Testkopie zonder doorgeven aan Pulseway | Niets geïnstalleerd, geen bestanden achtergebleven ✅ |
| Script in Pulseway = geteste versie | Vingerafdruk (SHA-256) vergeleken | Identiek ✅ |

## Goed om te weten

| Wat | Uitleg |
|---|---|
| Pulseway History toont "Patching manually started" | Ook als de workflow het startte. Workflow Activity toont de echte trigger (*Scheduled*) |
| Updates zoeken via PowerShell Direct (vanaf de host) blijft hangen | Daarom heb ik het zoeken in de test op de servers nagespeeld. In Pulseway, lokaal als SYSTEM, werkt het (bewezen op 17/12) |
| De mails komen binnen in naam van de accountbeheerder van B1TS | Zo verstuurt Pulseway de mails |
