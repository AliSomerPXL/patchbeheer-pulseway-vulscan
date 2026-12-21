# 5. Wekelijks scannen met VulScan

## De scanner

VulScan draait als **Docker-appliance** op een eigen Ubuntu-VM in het servers-VLAN (VULSCAN01, 10.0.10.12). De appliance verbindt alleen uitgaand met het portaal van RapidFire Tools (443) en de feed met kwetsbaarheden (873). Er is geen inkomende poort nodig. SSH staat niet aan: wat er niet is, kan ook niet aangevallen worden.

### Installatie (volgens "VulScan Appliance on Linux – easy install")

| Stap | Wat |
|---|---|
| 1. VM | Ubuntu 26.04.1 LTS, minstens 4 cores, 8 GB RAM en 60 GB vrij. VLAN 10, vast IP |
| 2. Schijf | De rootpartitie (LVM) vergroten tot de hele schijf: het script vraagt 45 GB vrij |
| 3. Portaal | Data Collectors → *Provision Vulnerability Scanner* → *Internal*. Dat geeft een Appliance ID en een Install Code (nooit tonen of delen) |
| 4. Script | Het installatiescript van RapidFire Tools uitvoeren met de Install Code, daarna herstarten |
| 5. Controle | `docker container ps -a`: de containers draaien, en de appliance staat online in het portaal |

De eerste scan duurt langer, omdat de appliance dan zijn database met kwetsbaarheden opbouwt (± 25 GB). Bij een update van de feed wordt die database opnieuw opgebouwd: hou rekening met de schijfruimte.

### Instellingen in het portaal

| Instelling | Waarde |
|---|---|
| Scandoelen | Op **IP-adres** (10.0.10.10, .11, .13, .14). Het domein eindigt op `.local`, en Ubuntu gebruikt `.local` ook voor mDNS |
| Scanprofiel | Standard |
| Credential | SMB, `B1TSLAB\svc-vulscan` |
| Tijdzone | UTC+01:00 (Brussel) |

## Scannen met aanmelding

Een scan zonder aanmelding ziet alleen wat van buitenaf zichtbaar is. Met aanmelding leest VulScan ook de geïnstalleerde software en updates.

| Onderdeel | Instelling |
|---|---|
| Scanaccount | `svc-vulscan` (OU Service-accounts), lid van GRP-VulScan-Scanners |
| Rechten | Lokale admin op de servers (nodig voor een scan met aanmelding) |
| Beperkingen | Mag niet lokaal of via RDP aanmelden, kan niet gedelegeerd worden |
| Firewall | Ping, SMB en RPC op de servers, **alleen vanaf de scanner** (GPO) |
| DNS | Reverse lookup-zones, zodat VulScan de volledige namen toont |

## Wekelijkse scan en mail

| Taak | Instelling |
|---|---|
| Scan "Stagiairs LAB - Wekelijkse scan" | DC01, RDS01, TEST-SRV01 en TEST-SRV02, Standard Scan, met het scanaccount, **elke zondag om 20:00** |
| Melding "Stagiairs LAB - Mail bij kwetsbaarheden" | **Elke maandag om 07:00**, alleen bevindingen met **CVSS 7 tot 10**, alleen deze servers, van de laatste 2 dagen |

De scan loopt **na** het patchweekend, zodat hij toont wat er na het patchen nog openstaat. Zonder ernstige bevindingen komt er geen mail.

![De vier servers als scandoel](../img/vulscan-wekelijks-doelen.jpg)
![Elke zondag om 20:00](../img/vulscan-wekelijks-zondag.jpg)
![Mail elke maandag om 07:00](../img/vulscan-mail-maandag.jpg)

## Belangrijke bevinding: VulScan zag de ontbrekende updates op Server 2022 niet

DC01, RDS01 en TEST-SRV02 stonden bij de start op een build van maart 2022 en misten dus jaren updates. Toch vond VulScan er bijna geen ontbrekende Windows-updates. De oorzaak zit waarschijnlijk in de feed waarop VulScan steunt (Greenbone). Ik telde in de Greenbone-feed hoeveel controles er per Windows-versie zijn voor ontbrekende updates:

| Besturingssysteem | Controles in de Greenbone-feed (eigen telling) |
|---|---|
| Windows 10 | ± 850 |
| Windows Server 2016 | 159 |
| Windows Server 2019 | 96 |
| Windows 11 | 95 |
| Windows Server 2025 | 14 |
| **Windows Server 2022** | **2** |

Uitgesloten oorzaken: het aanmelden werkte, de feed was actueel, Remote Registry stond aan.

![Controles per Windows-versie in de feed](../img/vulscan-feed-per-windowsversie.png)

**Gevolg:** een scanner die niets vindt, bewijst niet dat er niets is. Daarom:
- **Pulseway** is de bron voor de updatestatus, zeker op Server 2022, want het vraagt dat rechtstreeks aan Windows Update;
- **VulScan** controleert de configuratie, het netwerk en de updates op Server 2019, en controleert apart of het patchen gelukt is.

## Wat doe je met een bevinding?

| Aanpak | Wanneer | Hoe |
|---|---|---|
| **Patchen** | Er bestaat een update | Via Pulseway, in ringen |
| **Instellen** | Het probleem zit in een instelling | Via GPO of manueel, na een checkpoint |
| **Risico aanvaarden** | Oplossen kan niet of kost meer dan het risico | Noteren met een reden, en opnieuw bekijken bij de volgende scan |
