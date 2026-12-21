# 10. Overdracht en aanbevelingen

Het gerealiseerd resultaat wordt overgedragen aan B1TS: de bestanden, de uitleg en een demonstratie, met aanbevelingen voor het verdere gebruik.

## Wat wordt overgedragen

| Onderdeel | Waar | Stand |
|---|---|---|
| Deze documentatie | Deze repository | ✅ |
| Handleiding voor de technici | [8. Handleiding voor B1TS](08-handleiding-b1ts.md) | ✅ |
| Procedure om de oplossing bij een klant uit te rollen | [9. Uitrol bij een klant](09-uitrol-bij-klanten.md) | ✅ |
| Controlescript en schijfbewaking | [scripts](../scripts/README.md) en in Pulseway (map Stagiair) | ✅ |
| Workflows, patch-policies en scripts in Pulseway | Pulseway: Automation Hub → User Defined → Stagiair, Patch Management → Policies | ✅ actief |
| Wekelijkse scan en mail in VulScan | VulScan-portaal, site B1TS → Scan and Notification Tasks | ✅ actief |
| Het labo (HV01 met alle VM's, firewall, switch) | Labo van B1TS | ✅ in werking |
| Back-up van de firewallconfiguratie | Bij B1TS | ✅ |

Wachtwoorden en sleutels zitten niet in de overdracht op papier: ze blijven bij B1TS.

## Overdracht op de werkplek

| Stap | Inhoud | Met wie |
|---|---|---|
| **Uitleg** | Het idee, de onderdelen en het weekschema ([1. De oplossing](01-oplossing.md)), en waar alles staat in Pulseway en VulScan | Werkplekcoach |
| **Demonstratie** | Een weekend nalopen: Workflow Activity (welke stap koos elke server), de mails, de patchgeschiedenis en de VulScan-scan. Het controlescript live tonen met een testkopie, zonder iets te installeren | Werkplekcoach en betrokken technici |
| **Samen testen** | De handleiding samen doorlopen: een mail lezen en de juiste actie kiezen, een workflow pauzeren en weer activeren | Betrokken technici |
| **Feedback** | Opmerkingen verwerken in de handleiding | – |

## Aanbevelingen

### Voor het gebruik bij klanten

| Aanbeveling | Waarom |
|---|---|
| **Eerst bij één klant met een testserver** starten, en een paar weekends opvolgen | Zo zie je eerst of het goed werkt, voor je het bij meer klanten gebruikt |
| **Het patchvenster met de klant afspreken** en de klant informeren met de tekst uit de handleiding | Een herstart is niet te vermijden. Een klant die het weet, belt minder met vragen |
| **De mails naar een gedeelde mailbox of het ticketsysteem** sturen | Een STOP-mail wordt dan meteen een ticket, ook als de technicus afwezig is |
| **Wekelijks 5 minuten** de mails en Workflow Activity nalopen. Geen mail = zelf kijken | Alleen ingrijpen als het nodig is, maar niets missen |
| **Pulseway als bron voor de updatestatus** gebruiken, zeker voor Server 2022 | In mijn test zag VulScan de ontbrekende updates op Server 2022 niet |
| **Een echte back-up** vóór het patchweekend, buiten de server | Een checkpoint is geen back-up |

### Voor de verdere ontwikkeling

| Aanbeveling | Waarom |
|---|---|
| Uitgaand verkeer op de firewall beperken tot de bestemmingen uit [2. Netwerk en firewall](02-netwerk-en-firewall.md) | Alleen openzetten wat nodig is: een besmette server kan dan niet vrij naar buiten |
| De resterende bevindingen oplossen (TLS 1.0/1.1, TCP timestamps, Knipprogramma) | De servers nog beter beveiligen: wat overblijft, zijn instellingen |
| Software van andere makers (browsers, PDF-lezers) mee laten patchen | Pulseway kan dat ook. Aanvallers gebruiken die vaak om binnen te komen |
| De Hyper-V-host opnemen in een eigen, handmatig onderhoudsvenster | Ook de host heeft updates nodig, maar niet automatisch |
| MFA en rollen op Pulseway en VulScan nakijken voor alle accounts | Een beheertool geeft toegang tot alle klanten |
| De bevinding over Server 2022 melden aan RapidFire Tools | Andere klanten van VulScan kunnen hetzelfde probleem hebben |

## Wat de oplossing niet doet, en waarom

| Onderwerp | Keuze | Waarom |
|---|---|---|
| Rechtstreekse koppeling VulScan → Pulseway | Niet gebruikt | Er is geen officiële koppeling en de API is niet publiek gedocumenteerd. Pulseway patcht alles wat Microsoft aanbiedt, VulScan controleert achteraf |
| De Hyper-V-host automatisch patchen | Handmatig | Een herstart legt alle VM's plat |
| VPN naar de klant | Niet nodig | Agent en scanner verbinden alleen uitgaand. Een VPN kan nog altijd voor werk dat de tools niet kunnen |
| Werkplekken | Niet in dit project | De opdracht gaat over de servers van klanten met een lokale server |
