# Automatisch patchbeheer en kwetsbaarheidsscans met Pulseway en VulScan

Gerealiseerd resultaat – graduaatsproef **Systeem- en Netwerkbeheer**, Hogeschool PXL, 2026–2027

| | |
|---|---|
| **Student** | Ali Sömer |
| **PXL-coach** | Klaas Thys |
| **WPL-coach** | Isa Malekzadeh |
| **Werkplek** | B1TS BV |

## Wat is het?

Een oplossing waarmee B1TS de servers van een klant **elke week automatisch en veilig bijwerkt en controleert**, zonder ter plaatse te gaan en zonder herstarts tijdens de werkuren.

- **Pulseway** installeert de Windows-updates in het weekend, server per server in **ringen**. Een **controlescript** beslist elke 3 uur of het veilig is om een stap te zetten.
- **VulScan** scant daarna elke week alle servers op kwetsbaarheden, en stuurt een mail als er nog iets ernstigs openstaat.
- De technicus krijgt **per server een mail**: klaar, of wat er misliep. Hij grijpt alleen in als het nodig is.

De oplossing draait in een labo dat een typische klant van B1TS nabootst: een Hyper-V-server met een domeincontroller en een Remote Desktop-server, achter een WatchGuard-firewall.

## Hoe het werkt

```mermaid
flowchart LR
    A[Vrijdag 18:00<br/>Ring 1: testservers] --> B[Zaterdag 00:00<br/>Ring 2: RDS01]
    B --> C[Zaterdag 06:00<br/>Ring 3: DC01]
    C --> D[Zondag 18:00<br/>alles klaar]
    D --> E[Zondag 20:00<br/>VulScan scant]
    E --> F[Maandag 07:00<br/>mail bij CVSS 7+]
```

Per server, elke 3 uur:

```mermaid
flowchart TD
    S[Controlescript in Pulseway<br/>kijkt alleen] --> W{Antwoord}
    W -->|WACHT| N[niets doen]
    W -->|PATCH| P[patch-policy starten]
    W -->|HERSTART| R[herstart na 5 min]
    W -->|STOP| M1[mail: patchen gestopt + reden]
    W -->|KLAAR| M2[mail: volledig gepatcht]
```

## Inhoud

| Document | Wat |
|---|---|
| [0. Plan van aanpak en realisatie](docs/00-plan-van-aanpak-en-realisatie.md) | Per fase: het doel en wat er gerealiseerd is |
| [1. De oplossing](docs/01-oplossing.md) | Het idee, de onderdelen en het weekschema |
| [2. Netwerk en firewall](docs/02-netwerk-en-firewall.md) | VLAN's, WatchGuard (interfaces, DHCP, policies, uitgaand verkeer), UniFi-switch en het netwerk van de host |
| [3. Servers en Active Directory](docs/03-servers-en-active-directory.md) | Hyper-V-host, alle VM's, DC01, AD, GPO's, RDS en de scanner |
| [4. Automatisch patchen](docs/04-automatisch-patchen.md) | Patch-policies, controlescript, workflows en mails in Pulseway |
| [5. Wekelijks scannen](docs/05-wekelijks-scannen.md) | VulScan-appliance, scanaccount, wekelijkse scan en mail |
| [6. Resultaten en tests](docs/06-resultaten-en-tests.md) | Voor- en nameting, de automatische run en alle tests |
| [7. Beveiliging](docs/07-beveiliging.md) | Risico's, maatregelen, tests en mensen bewust maken |
| [8. Handleiding voor B1TS](docs/08-handleiding-b1ts.md) | Wat elke mail betekent en wat je moet doen |
| [9. Uitrol bij een klant](docs/09-uitrol-bij-klanten.md) | Stappen, aanpassingen en wat er nieuw aan is |
| [10. Overdracht en aanbevelingen](docs/10-overdracht-en-aanbevelingen.md) | Wat overgedragen wordt, demo op de werkplek, aanbevelingen |
| [Scripts](scripts/README.md) | Het controlescript en de schijfbewaking |

In deze repository staan geen wachtwoorden, sleutels, licentiecodes, mailadressen of gegevens van klanten van B1TS.
