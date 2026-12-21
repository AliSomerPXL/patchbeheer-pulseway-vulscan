# Plan van aanpak en realisatie

Per fase uit het plan van aanpak: het doel, de mijlpaal en wat er gerealiseerd is.

![Tijdsplanning november 2026 – januari 2027](../img/planning-gantt.png)

| # | Fase | Periode | Mijlpaal | Stand |
|---|---|---|---|---|
| 1 | Voorbereiding en onderzoek | W1 (02/11 – 08/11) | Onderzoek afgerond, doelstellingen vast | ✅ |
| 2 | Ontwerp server- en netwerkomgeving | W2 (09/11 – 15/11) | Ontwerp klaar | ✅ |
| 3 | Opzetten server- en netwerkomgeving | W3 (16/11 – 22/11), uitgebreid tot 09/12 | Labo werkt | ✅ |
| 4 | Veilige toegang tot klantomgevingen | W3 – W6 (16/11 – 13/12) | Aanpak gekozen en ingesteld | ✅ |
| 5 | Automatisch patchbeheer en kwetsbaarheidsscans | W4 – W7 (23/11 – 20/12) | Automatisch patchen en scannen actief | ✅ |
| 6 | Testen en verbeteren | W7 – W10 (14/12 – 10/01) | Gerealiseerd resultaat (10/01) | loopt volgens planning |
| 7 | Documentatie en rapportering | W1 – W11 (02/11 – 17/01) | Rapport (17/01) | loopt volgens planning |
| 8 | Reflectie en afronding | W11 (11/01 – 17/01) | Graduaatsproef afgerond | gepland |

## Fase 1 – Voorbereiding en onderzoek

**Doel:** onderzoek afgerond en de aanpak van de testomgeving bepaald.

**Gerealiseerd:**
- Hardware, licenties en netwerkapparatuur in het labo in kaart gebracht, en met de werkplekcoach afgesproken wat wel en niet in het project zit.
- De werking van Pulseway (agent, patch-policies, regels) en VulScan (appliance, scantypes, meldingen) onderzocht.
- Meetbare doelstellingen opgesteld.
- De theorie uitgezocht: wat CVE en CVSS zijn, en hoe patchen en scannen samen werken.

```mermaid
flowchart LR
    A[Scannen<br/>VulScan] --> B[Beoordelen<br/>CVE en CVSS]
    B --> C[Patchen<br/>Pulseway]
    C --> D[Controleren<br/>herscan]
    D --> A
```

*Scannen, beoordelen, patchen en opnieuw controleren: daar draait het project om.*

## Fase 2 – Ontwerp

**Doel:** ontwerp klaar met opslag, VM's, IP-plan, VLAN's en firewallregels.

**Gerealiseerd:**
- Drie VLAN's: beheer (99), servers (10) en clients (20), elk met een eigen subnet.
- Een overzicht van de VM's met geheugen, CPU en schijf, en waarom ik voor deze RAID koos.
- Een firewallontwerp met het principe "standaard alles dicht".

```mermaid
flowchart TB
    NET((Internet)) --- FW[WatchGuard-firewall]
    FW --- SW[UniFi-switch]
    SW --- V99[VLAN 99 – Beheer<br/>Hyper-V-host HV01]
    SW --- V10[VLAN 10 – Servers<br/>DC01 · RDS01 · VULSCAN01<br/>TEST-SRV01 · TEST-SRV02]
    SW --- V20[VLAN 20 – Clients]
```

*Netwerkontwerp: elk soort toestel in zijn eigen VLAN, alle verkeer ertussen via de firewall. Details in [2. Netwerk en firewall](02-netwerk-en-firewall.md).*

## Fase 3 – Opzetten

**Doel:** een werkende Hyper-V-omgeving met AD, DNS en RDS, aangesloten op een beveiligd netwerk.

**Gerealiseerd:**
- Hyper-V-host HV01 met vijf servers: DC01 (AD en DNS), RDS01 (Remote Desktop), twee testservers (Server 2019 en 2022) en de VulScan-scanner.
- WatchGuard en UniFi-switch met VLAN's, beheer in een apart VLAN.
- Een tweede testserver met Server 2022 toegevoegd, zodat updates voor de productieservers eerst op dezelfde Windows-versie getest worden.
- Extra opslag (schijf V:) toegevoegd voor de VM's en de checkpoints.
- Een GPO die automatische updates uitschakelt, zodat alleen Pulseway beslist wat er geïnstalleerd wordt.

| Hyper-V klaar op HV01 | De eerste server, DC01, aanmaken |
|---|---|
| ![Hyper-V-beheer op HV01](../img/hyperv-beheer.jpg) | ![DC01 aanmaken](../img/dc01-aanmaken.jpg) |

## Fase 4 – Veilige toegang tot klantomgevingen

**Doel:** een aanpak voor veilige toegang tot klantomgevingen gekozen, ingesteld en getest.

**Gerealiseerd:**
- Vijf aanpakken vergeleken op vaste criteria: agent, scanner bij de klant, VPN, port forwarding en jump host.
- **Gekozen: de Pulseway-agent en de VulScan-scanner.** Beide verbinden alleen uitgaand. Bij de klant staat **geen enkele poort open**, en een VPN is daardoor niet nodig om te scannen en te patchen.
- Een scanaccount met beperkte rechten: geen aanmelding lokaal of via RDP, geen delegatie, en firewallregels die alleen de scanner toelaten.
- Bekeken hoe de beheertools zelf beveiligd zijn (MFA, rollen, logging), met het voorbeeld van de aanval op Kaseya VSA (2021).
- Een checklist om een klantomgeving veilig te benaderen.

```mermaid
flowchart LR
    subgraph Klant["Bij de klant – geen open poorten"]
        AG[Pulseway-agent<br/>op elke server]
        SC[VulScan-scanner]
    end
    subgraph Cloud["Cloud"]
        PW[Pulseway]
        VS[VulScan-portaal]
    end
    T[Technicus B1TS] --> PW
    T --> VS
    AG -- "alleen uitgaand (HTTPS)" --> PW
    SC -- "alleen uitgaand" --> VS
```

*De gekozen aanpak: agent en scanner maken zelf verbinding naar buiten, niemand komt van buiten binnen.*

## Fase 5 – Automatisch patchbeheer en kwetsbaarheidsscans

**Doel:** automatische scans en updates, met meldingen, die op afstand op te volgen zijn.

**Gerealiseerd:**
- VulScan scant met aanmelding alle servers. Een voor- en nameting toont het effect van het patchen: **van 64 naar 19 kwetsbaarheden, kritiek van 21 naar 0**.
- Pulseway patcht in **drie ringen**: eerst de testservers, dan RDS01, als laatste DC01.
- Het patchen is **volledig automatisch**: een controlescript en workflows patchen in het weekend per ring en mailen het resultaat per server.
- VulScan scant **elke week** na het patchweekend en mailt bij ernstige bevindingen.
- Een aparte bewaking van de schijfruimte van de Hyper-V-host.
- Alles is op afstand op te volgen in Pulseway en VulScan.

```mermaid
flowchart LR
    A[Vrijdag 18:00<br/>Ring 1: testservers] --> B[Zaterdag 00:00<br/>Ring 2: RDS01]
    B --> C[Zaterdag 06:00<br/>Ring 3: DC01]
    C --> D[Zondag 20:00<br/>VulScan-scan]
    D --> E[Maandag 07:00<br/>mail bij ernstige bevindingen]
```

| Vóór het patchen | Na het patchen |
|---|---|
| ![VulScan vóór](../img/vulscan-voor-test-srv01.jpg) | ![VulScan na](../img/vulscan-na-alle-servers.jpg) |

![De vier workflows actief in Pulseway](../img/workflows-actief.jpg)

## Fase 6 – Testen en verbeteren

**Doel:** de werking van scans en updates getest en nagekeken.

**Gerealiseerd tot nu:**
- Scan → patch → opnieuw scannen helemaal doorlopen en vergeleken per server.
- Eerste automatische patchrun zonder tussenkomst (17/12).
- Het controlescript getest op de vier servers: 56 controles, alle juist.
- **Eerste volledig automatische patchweekend (18 – 21/12): alle vier de servers gepatcht in hun ring, elk met een mail "volledig gepatcht".**
- **Eerste wekelijkse scan (20/12): geen nieuwe ernstige bevindingen, 0 kritiek.**
- Nieuwe kritieke updates stonden binnen 9 dagen op de servers.
- Een overzicht van de veiligheidsrisico's met maatregelen en tests.

| Ring 1 – TEST-SRV01, vr 22:04 | Ring 3 – DC01, za 10:05 |
|---|---|
| ![Mail TEST-SRV01](../img/mail-klaar-test-srv01.png) | ![Mail DC01](../img/mail-klaar-dc01.png) |

**Volgt:** de volgende weekends en wekelijkse scans opvolgen, en de overige veiligheidstests. Alle resultaten in [6. Resultaten en tests](06-resultaten-en-tests.md).

## Fase 7 – Documentatie en rapportering

**Doel:** technische documentatie en eindrapport.

**Gerealiseerd tot nu:**
- Deze documentatie van het eindresultaat.
- Een handleiding voor de technici van B1TS en een procedure om de oplossing bij een klant uit te rollen.

| Document | Voor wie |
|---|---|
| [8. Handleiding voor B1TS](08-handleiding-b1ts.md) | De technici die de mails opvolgen |
| [9. Uitrol bij klanten](09-uitrol-bij-klanten.md) | De technicus die de oplossing bij een nieuwe klant instelt |
| [10. Overdracht en aanbevelingen](10-overdracht-en-aanbevelingen.md) | B1TS bij de overdracht |

**Volgt:** het eindrapport (17/01/2027).

## Fase 8 – Reflectie en afronding

**Doel:** persoonlijke reflectie en een afgeronde graduaatsproef.

**Gepland:** de doelstellingen naast de resultaten leggen, het rapport afwerken en de verdediging voorbereiden (11/01 – 17/01/2027).
