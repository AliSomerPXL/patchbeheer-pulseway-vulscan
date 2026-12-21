# 3. Servers en Active Directory

Dit document beschrijft de Hyper-V-host, alle servers, Active Directory, DNS, de GPO's en de Remote Desktop-server. Er staan geen wachtwoorden in.

## Hyper-V-host HV01

| Instelling | Waarde |
|---|---|
| Hardware | HP ProLiant DL380p Gen8, Intel Xeon E5-2620 (24 logische processoren), 240 GB RAM |
| OS | Windows Server 2022 met de rol Hyper-V |
| Opslag | **C:** RAID 0 van 2 × 146 GB (± 273 GB) · **V:** RAID 0 van 2 × 146 GB (± 273 GB), via HP Smart Array |
| Standaardmappen Hyper-V | `V:\Hyper-V\Virtual Machines` en `V:\Hyper-V\Virtual Hard Disks`, ISO's in `V:\ISO` |
| Netwerk | `vSwitch-Extern` op Ethernet 3, IP 10.0.1.10 (VLAN 99), zie [2. Netwerk en firewall](02-netwerk-en-firewall.md) |
| Beheer | OpenSSH Server (automatisch gestart). De Windows Firewall blokkeert ping, SSH en WinRM werken |
| Domein | **Geen lid van het domein** |
| Pulseway-agent | Ja (groep Hyper-V), voor bewaking. Wordt niet automatisch gepatcht |

**Waarom HV01 niet in het domein zit:** de domeincontroller draait als VM op HV01. De host start eerder op dan DC01 en mag daar niet van afhangen. Een gestolen domeinaccount geeft zo ook geen directe toegang tot de hypervisor.

**Waarom HV01 niet automatisch gepatcht wordt:** een herstart van de host legt alle VM's tegelijk plat. Dat gebeurt handmatig, in een afgesproken venster.

## Virtuele machines

| VM | OS | Gen | RAM | vCPU | Schijf (max) | VLAN | IP | Op |
|---|---|---|---|---|---|---|---|---|
| DC01 | Windows Server 2022 Standard Evaluation | 2 | 4 GB vast | 2 | 40 GB dynamisch | 10 | 10.0.10.10 | V: |
| RDS01 | Windows Server 2022 Evaluation (Desktop Experience) | 2 | 8 GB | 4 | 60 GB dynamisch | 10 | 10.0.10.11 | C: |
| VULSCAN01 | Ubuntu 26.04.1 LTS + VulScan Docker-appliance | 2 | 8 GB | 4 | 80 GB | 10 | 10.0.10.12 | C: |
| TEST-SRV01 | Windows Server 2019 Evaluation (Desktop Experience) | 2 | 4 GB | 2 | 40 GB dynamisch | 10 | 10.0.10.13 | V: |
| TEST-SRV02 | Windows Server 2022 Standard Evaluation | 2 | 4 GB vast | 2 | 40 GB | 10 | 10.0.10.14 | V: |

- Alle servers: gateway 10.0.10.1, DNS 10.0.10.10 (DC01), tijdzone Brussel, lid van `b1tslab.local` (behalve VULSCAN01).
- **Licenties:** evaluatieversies van 180 dagen (tot ± mei 2027). Bij een klant: met één licentie Windows Server Standard mag je 2 VM's draaien op die host.
- **Twee testservers:** TEST-SRV02 draait dezelfde versie als DC01 en RDS01, zodat een update eerst op die versie getest wordt. TEST-SRV01 toont het effect op Server 2019.
- **Checkpoint** "Baseline 2026-12-09 14.15 - voor patchen" op de servers, om terug te kunnen gaan. Een checkpoint is geen back-up: het staat op dezelfde schijven.

## DC01 – domeincontroller

| Instelling | Waarde |
|---|---|
| Rollen | Active Directory Domain Services, DNS |
| Forest / domein | `b1tslab.local`, NetBIOS-naam `B1TSLAB` |
| Domein- en forestniveau | Windows Server 2016 (hoogste niveau voor Server 2022) |
| DNS-client | 10.0.10.10, daarna 127.0.0.1 |
| DNS-forwarders | 9.9.9.9 en 8.8.8.8 |
| Reverse lookup-zones | 10.0.10.x en 10.0.20.x, met PTR-records (VulScan toont zo volledige namen) |
| Tijd | NTP van 0.be.pool.ntp.org en 1.be.pool.ntp.org. De tijdsynchronisatie van Hyper-V staat in de VM uit |

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
Install-ADDSForest -DomainName "b1tslab.local" -DomainNetbiosName "B1TSLAB" -InstallDns
Set-DnsServerForwarder -IPAddress 9.9.9.9,8.8.8.8
w32tm /config /manualpeerlist:"0.be.pool.ntp.org,0x8 1.be.pool.ntp.org,0x8" /syncfromflags:manual /reliable:yes /update
```

**Waarom de tijd niet van Hyper-V komt:** de domeincontroller is de tijdsbron van het domein. Kerberos werkt niet als de klokken te ver uit elkaar liggen. Een DC haalt zijn tijd daarom zelf van een betrouwbare NTP-bron.

**Controle:** NTDS, DNS, Netlogon en KDC draaien, de shares SYSVOL en NETLOGON bestaan, en DNS vindt google.com, b1tslab.local en het SRV-record van de domeincontroller.

## Active Directory

```
b1tslab.local
└── B1TSLAB
    ├── Servers          RDS01, TEST-SRV01, TEST-SRV02
    ├── Werkstations
    ├── Gebruikers       rds.test1, rds.test2
    ├── Groepen          GRP-RDS-Users, GRP-VulScan-Scanners
    └── Service-accounts svc-vulscan
```

| Object | Wat |
|---|---|
| GRP-RDS-Users | Mag aanmelden op RDS01. Leden: rds.test1, rds.test2 |
| GRP-VulScan-Scanners | Lokale admin op de servers via GPO. Lid: svc-vulscan |
| svc-vulscan | Scanaccount voor VulScan: wachtwoord verloopt niet, *"Account is sensitive and cannot be delegated"*, mag niet lokaal of via RDP aanmelden |

## GPO's

| GPO | Gekoppeld aan | Instellingen |
|---|---|---|
| **SRV - Windows Update handmatig (Pulseway)** | Servers, Domain Controllers | *Configure Automatic Updates* = melden, niet zelf downloaden of installeren (AUOptions = 2). Alleen Pulseway installeert |
| **SRV - VulScan toegang** | Servers, Domain Controllers | Inkomende firewallregels **alleen vanaf 10.0.10.12**: ping (ICMPv4), SMB (TCP 445), RPC (TCP 135 en de dynamische poorten voor WMI) |
| **SRV - VulScan lokale admin** | Servers, Domain Controllers | Restricted Groups: GRP-VulScan-Scanners lid van de lokale Administrators ("Member Of", bestaande leden blijven). *Deny log on locally* en *Deny log on through Remote Desktop Services* voor de groep |
| **WS - VulScan Remote Registry** | Werkstations | Dienst Remote Registry op Automatic, zodat VulScan op werkplekken de updates kan lezen |

Gecontroleerd met RSOP: de vier firewallregels staan op elke server, de groep is lokale admin en de weigering voor lokaal en RDP aanmelden is toegepast.

**Waarom het scanaccount adminrechten heeft:** een scan met aanmelding heeft adminrechten nodig (bestandsversies en register lezen). Op een domeincontroller is lokale admin gelijk aan domeinadmin. Om het risico klein te houden: het account kan niet aanmelden op de server (ook niet via RDP), het kan niet gedelegeerd worden, en de scanpoorten staan alleen open voor de scanner.

## RDS01 – Remote Desktop

| Instelling | Waarde |
|---|---|
| Rollen | RD Session Host en RD Licensing (geen Connection Broker nodig voor één server) |
| Netwerkverificatie | NLA aan: eerst aanmelden, dan pas een sessie |
| Licentiemodus | Per User. Zonder licenties werkt RDS 120 dagen |
| Wie mag aanmelden | Alleen de groep GRP-RDS-Users |
| Bereikbaarheid | Poort 3389 alleen intern. Geen RDP naar buiten |

## VULSCAN01 – scanner

| Instelling | Waarde |
|---|---|
| OS | Ubuntu 26.04.1 LTS, vast IP 10.0.10.12, gateway 10.0.10.1, DNS 10.0.10.10 |
| Schijf | Rootpartitie (LVM) vergroot tot de hele schijf: `lvextend -l +100%FREE -r /dev/ubuntu-vg/ubuntu-lv` |
| Appliance | VulScan Docker-appliance (installatiescript van RapidFire Tools), controle met `docker container ps -a` |
| SSH | Niet geïnstalleerd: niet nodig, en wat er niet is, kan ook niet aangevallen worden |
| Beheer | Via de Pulseway-agent (terminal) en het VulScan-portaal |

Meer over de scanner in [5. Wekelijks scannen](05-wekelijks-scannen.md).

## Testservers

TEST-SRV01 en TEST-SRV02 zijn lid van het domein (OU Servers) en krijgen dezelfde GPO's als de productieservers. Ze vormen **Ring 1**: elke update komt eerst daar terecht.

Een nieuwe server werkt zichzelf niet bij vóór de GPO actief is, als je in deze volgorde werkt:
1. De VM aanmaken zonder netwerk.
2. Windows Update op melden zetten (AUOptions = 2), de naam en de tijdzone instellen.
3. Pas dan het netwerk koppelen, het IP instellen en de server lid maken van het domein.
