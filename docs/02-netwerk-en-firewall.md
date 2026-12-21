# 2. Netwerk en firewall

Dit document beschrijft alle netwerkinstellingen van het labo: de WatchGuard-firewall, de UniFi-switch en het netwerk van de Hyper-V-host. Er staan geen wachtwoorden, serienummers of licentiecodes in.

## Apparaten

| Apparaat | Model | Details |
|---|---|---|
| Firewall | WatchGuard Firebox T40 | Fireware 12.11.3, naam `T40-FB-LAB`, beheer via de Web UI |
| Switch | UniFi USW-Flex-2.5G-5 | 5 poorten, beheerd via de UniFi-cloud met de Firebox als *Third-party Gateway* |
| Hyper-V-host | HP ProLiant DL380p Gen8 (HV01) | 4 netwerkpoorten, waarvan 1 in gebruik (Ethernet 3) |

## Schema

```mermaid
flowchart TB
    I[Internet / netwerk B1TS] -->|poort 0 · External · DHCP| FW[WatchGuard Firebox T40]
    FW -->|poort 1 · trunk: 99, 10, 20 tagged| SW1[UniFi-switch poort 1]
    SW2[UniFi-switch poort 2<br/>native 99 · tagged 10, 20] --> HV[HV01 · Ethernet 3<br/>vSwitch-Extern]
    SW4[UniFi-switch poort 4<br/>native 99] --> L[Beheerlaptop]
    HV --> V10[VM's in VLAN 10]
```

## VLAN's en adressen

| VLAN | Naam | Subnet | Gateway | Wat zit erin |
|---|---|---|---|---|
| 99 | MGMT | 10.0.1.0/24 | 10.0.1.1 | Firewall, switch, Hyper-V-host, beheerlaptop |
| 10 | SERVERS | 10.0.10.0/24 | 10.0.10.1 | DC01, RDS01, VULSCAN01, TEST-SRV01, TEST-SRV02 |
| 20 | CLIENTS | 10.0.20.0/24 | 10.0.20.1 | Voorzien voor werkplekken |
| 1 | Default | – | – | Nergens gebruikt |

- **Beheer zit niet in VLAN 1.** Dat is het standaard-VLAN: nieuwe of niet-ingestelde poorten komen er vanzelf in terecht. Iemand die een kabel in een vrije poort steekt, zou anders meteen op het beheernetwerk zitten. VLAN 1 wordt nergens gebruikt: een toestel dat erin belandt, krijgt geen IP.
- Het beheer-VLAN heeft nummer 99 maar gebruikt 10.0.1.0/24. Het nummer en het bereik komen expres niet overeen.
- Er is geen gast-VLAN: dat is niet nodig in het labo.

### Vaste adressen

Vaste adressen liggen onder .100, want de DHCP-pool begint bij .100.

| Toestel | IP | VLAN |
|---|---|---|
| WatchGuard | .1 in elk VLAN (beheer op 10.0.1.1) | alle |
| UniFi-switch | 10.0.1.2 | 99 |
| HV01 (host) | 10.0.1.10 | 99 |
| DC01 | 10.0.10.10 | 10 |
| RDS01 | 10.0.10.11 | 10 |
| VULSCAN01 | 10.0.10.12 | 10 |
| TEST-SRV01 | 10.0.10.13 | 10 |
| TEST-SRV02 | 10.0.10.14 | 10 |

## Bekabeling

| Van | Naar | Soort |
|---|---|---|
| Netwerk B1TS | Firebox poort 0 | External, DHCP |
| Firebox poort 1 | Switch poort 1 | Trunk: VLAN 99, 10 en 20 tagged |
| Switch poort 2 | HV01 Ethernet 3 | Trunk: native 99, tagged 10 en 20 |
| Switch poort 4 | Beheerlaptop | Toegang: native 99 |
| Switch poort 3 en 5 | – | Uitgeschakeld |

## WatchGuard Firebox T40

### Interfaces en VLAN's

| Interface | Type | Zone | Instelling |
|---|---|---|---|
| Poort 0 | External | External | DHCP van het netwerk van B1TS |
| Poort 1 | VLAN | – | Member van de 3 VLAN's hieronder, alle **tagged** |
| VLAN 99 MGMT | VLAN | Trusted | 10.0.1.1/24 |
| VLAN 10 SERVERS | VLAN | Trusted | 10.0.10.1/24 |
| VLAN 20 CLIENTS | VLAN | Trusted | 10.0.20.1/24 |

Er gaat geen untagged verkeer over poort 1: alle VLAN's zijn tagged.

### DHCP per VLAN

| VLAN | Pool | DNS-servers | Domeinnaam |
|---|---|---|---|
| 99 MGMT | 10.0.1.100 – 10.0.1.199 | 9.9.9.9, 8.8.8.8 | – |
| 10 SERVERS | 10.0.10.100 – 10.0.10.199 | 10.0.10.10 (DC01) | b1tslab.local |
| 20 CLIENTS | 10.0.20.100 – 10.0.20.199 | 10.0.10.10 (DC01) | b1tslab.local |

**Gebruik 1.1.1.1 niet als DNS.** Vanaf het netwerk van B1TS werkt DNS naar 1.1.1.1 niet, terwijl een ping wel lukt. Met 1.1.1.1 als DNS werkt internet niet en adopteert de switch niet.

### Policies

Verkeer tussen de VLAN's is standaard geblokkeerd. Alleen deze policies laten iets toe:

| Policy | Van | Naar | Poorten | Waarom |
|---|---|---|---|---|
| CLIENTS-naar-DC01 | VLAN 20 | DC01 (10.0.10.10) | TCP 53, 88, 135, 389, 445, 464, 636, 3268–3269, 49152–65535 · UDP 53, 88, 123, 389, 464 | DNS, Kerberos, LDAP, SMB, RPC, GPO's en tijd voor werkplekken in het domein |
| VULSCAN-naar-CLIENTS | VULSCAN01 (10.0.10.12) | 10.0.20.0/24 | alle | De scanner kan werkplekken scannen. Alleen de scanner mag dat |
| Outgoing (standaard) | Trusted | Internet | TCP/UDP | Uitgaand verkeer (zie hieronder) |

- Er is **geen enkele regel van buiten naar binnen**: geen port forwarding, geen NAT, geen RDP naar buiten.
- Clients kunnen niet naar RDS01, de testservers, de scanner of het beheernetwerk.
- De servers scannen gebeurt binnen VLAN 10. Dat verkeer gaat niet langs de firewall. Op de servers laat een GPO de scanpoorten alleen toe vanaf de scanner (zie [3. Servers en Active Directory](03-servers-en-active-directory.md)).
- De WatchGuard bekijkt de policies van boven naar onder. De eerste die past, wint.

### Uitgaand verkeer

Deze uitgaande verbindingen zijn nodig voor de oplossing:

| Van | Naar | Poort | Waarvoor |
|---|---|---|---|
| Alle servers | Pulseway-cloud | TCP 443 | Pulseway-agent |
| Alle servers | Microsoft Update | TCP 443 en 80 | Windows Update, controle van certificaten (CRL en OCSP) |
| VULSCAN01 | gatekeeper.rapidfiretools.com, go(-eu).rapidfiretools.com, wcflb(-eu).rapidfiretools.com, download.rapidfiretools.com, api.ndglue.com | TCP 443 | Registratie, opdrachten en updates van de scanner |
| VULSCAN01 | feed.community.greenbone.net | TCP 873 | Feed met kwetsbaarheden |
| DC01 | 9.9.9.9, 8.8.8.8 | UDP/TCP 53 | DNS-forwarders |
| DC01 | 0.be.pool.ntp.org, 1.be.pool.ntp.org | UDP 123 | Tijd van het domein |

### Beheer

| Instelling | Waarde |
|---|---|
| Web UI | `https://10.0.1.1:8080`, alleen bereikbaar vanuit VLAN 99. De certificaatwaarschuwing is normaal |
| Sessies | Fireware laat één admin-sessie tegelijk toe: altijd uitloggen |
| Back-up | Configuratie geëxporteerd vóór de wijzigingen van 09/12/2026 |

## UniFi-switch

### Algemeen

| Instelling | Waarde |
|---|---|
| IP | 10.0.1.2, gateway 10.0.1.1 (vast) |
| Management-VLAN | MGMT (99), via *Network Override* |
| Beheer | UniFi-cloud, met de Firebox als *Third-party Gateway* |

### Networks

Alle netwerken zijn **VLAN-only**: de switch doet geen routing, dat doet de Firebox. **DHCP Guarding** staat aan en vertrouwt alleen de Firebox.

| Network | VLAN | Vertrouwde DHCP-server |
|---|---|---|
| MGMT | 99 | 10.0.1.1 |
| SERVERS | 10 | 10.0.10.1 |
| CLIENTS | 20 | 10.0.20.1 |

UniFi vult bij een nieuw netwerk standaard 192.168.2.1 in als vertrouwde DHCP-server. Pas dat altijd aan, anders blokkeert de switch de DHCP van de Firebox.

### Port Manager

| Poort | Naam | Native VLAN | Tagged VLAN's |
|---|---|---|---|
| 1 | WatchGuard (uplink) | 1 (nergens gebruikt) | 99, 10, 20 |
| 2 | hv01 | 99 | 10, 20 |
| 3 | – | uitgeschakeld | – |
| 4 | Beheer | 99 | geen |
| 5 | – | uitgeschakeld | – |

Een laptop of de host stuurt zelf geen VLAN-tag mee: de native VLAN van de poort bepaalt in welk VLAN ze terechtkomen. Een VM krijgt zijn tag van Hyper-V. Bewerk poorten **apart**: samen bewerken kopieert de naam en de tags van de ene poort naar de andere.

## Netwerk van de Hyper-V-host

| Instelling | Waarde |
|---|---|
| Virtuele switch | `vSwitch-Extern` (extern), gekoppeld aan Ethernet 3 |
| Beheersysteem mag de adapter delen | Aan |
| VLAN-identificatie voor het beheersysteem | **Uit**: de host stuurt untagged en komt via switchpoort 2 in VLAN 99 |
| IP van de host | 10.0.1.10/24, gateway 10.0.1.1, DNS 9.9.9.9 en 8.8.8.8 |
| VLAN per VM | Access-modus met het VLAN-id op de netwerkadapter |

```powershell
Set-VMNetworkAdapterVlan -VMName DC01 -Access -VlanId 10   # VM in VLAN 10
Get-VMNetworkAdapterVlan -VMName *                         # controle
```

**Zet op de host geen VLAN-id 99.** Switchpoort 2 stuurt VLAN 99 zonder tag naar de host. Een host met VLAN-id 99 neemt alleen verkeer met tag 99 en gooit het antwoord weg. De host is dan alleen nog met een scherm en toetsenbord te herstellen.

## Controle

Vanaf de beheerlaptop op switchpoort 4:

```powershell
Test-NetConnection 10.0.1.1 -Port 8080   # Web UI van de Firebox
Test-NetConnection 10.0.1.2 -Port 22     # switch
Test-NetConnection 10.0.1.10 -Port 22    # HV01
Resolve-DnsName google.com -Server 9.9.9.9
Test-NetConnection google.com -Port 443  # internet
```

Alle vijf geslaagd. In de clientlijst van UniFi staan de servers in SERVERS en de host en de beheerlaptop in MGMT.
