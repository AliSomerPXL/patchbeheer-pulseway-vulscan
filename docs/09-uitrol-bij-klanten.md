# 9. Uitrol bij een klant

Het labo is een nagebouwde klant van B1TS: een lokale server met Hyper-V, een domeincontroller en een RDS-server. Hier beschrijf ik hoe B1TS dezelfde oplossing bij een echte klant kan inzetten, wat je moet aanpassen en waar de grenzen liggen.

## Wat de klant krijgt

- **Elk weekend automatisch gepatcht**, per ring, zonder herstarts tijdens de werkuren.
- **Een controle vóór elke stap**: er wordt niet gepatcht als de schijf bijna vol is, als Windows nog bezig is of als een server blijft herstarten.
- **Elke week een kwetsbaarheidsscan**, met een mail als er iets ernstigs openstaat.
- **Een mail per server** na elk weekend, zodat de technicus weet dat alles in orde is, of wat hij moet doen.

## Stappen per klant

| # | Stap | Wie | Tijd (schatting) |
|---|---|---|---|
| 1 | Servers indelen in ringen: een testserver of de minst kritieke server eerst, de domeincontroller als laatste | Technicus met de klant | 30 min |
| 2 | Patchvenster afspreken met de klant (in het labo: vrijdag 18:00 tot zondag 18:00) en de klant informeren (tekst in de [handleiding](08-handleiding-b1ts.md), §7) | Technicus met de klant | 30 min |
| 3 | Pulseway-agent op elke server (via GPO of ter plaatse) | Technicus | 15 min per server |
| 4 | Windows Update via GPO op "melden" zetten (AUOptions = 2), zodat alleen Pulseway installeert | Technicus | 15 min |
| 5 | Patch-policy per ring, zonder eigen schema, met "herstart indien nodig" | Technicus | 30 min |
| 6 | In het controlescript de servernamen, het domein en de startuur per ring invullen (`$StartNaUren`, `$ToegelatenDomein`) | Technicus | 15 min |
| 7 | Per server een workflow maken (context **Device**), met de mails naar het team van B1TS | Technicus | 15 min per server |
| 8 | VulScan-appliance bij de klant, scanaccount met GPO's, wekelijkse scan na het patchvenster en een mail bij CVSS 7 of hoger | Technicus | 2 uur |
| 9 | Eerst testen met een testkopie van het script (zonder doorgeven aan Pulseway), daarna de workflows op Active | Technicus | 1 uur |
| 10 | Eerste weekend nakijken: mails, Workflow Activity, scan | Technicus | 30 min |

Voor een klant met 3 servers is dat ongeveer **een werkdag**, en het meeste daarvan doe je maar één keer. Daarna kost het opvolgen een paar minuten per week: de mails lezen en alleen ingrijpen bij een STOP-mail of een VulScan-mail.

## Wat je moet aanpassen per klant

| Onderdeel | In het labo | Bij een klant |
|---|---|---|
| Servers en ringen | TEST-SRV01/02, RDS01, DC01 | De servers van de klant. Geen testserver? Dan de minst kritieke server als Ring 1 |
| Patchvenster | Weekend | Afspreken met de klant (bv. een zorginstelling die ook in het weekend werkt) |
| Mails | Naar mijn PXL-adres | Naar een gedeelde mailbox of het ticketsysteem van B1TS |
| Hyper-V-host | Niet automatisch | Handmatig in een apart venster, of als laatste ring met een afspraak |
| Opslag en back-up | RAID 0, checkpoints | RAID die tegen een kapotte schijf kan (bv. RAID 1) en een echte back-up buiten de server, vóór het patchweekend |
| Wachtwoorden | Labo | Per account een eigen wachtwoord, in een wachtwoordkluis |

## Wat er nieuw aan is

**Voor de werkplek:**
- **Eerst kijken, dan pas één stap doen.** Een gewone patch-policy installeert op een vast uur, ook als de schijf vol is of Windows nog bezig is. Het controlescript beslist elke 3 uur of het veilig is en doet maar één stap tegelijk. Dat voorkomt de problemen die ik zelf tegenkwam (volle schijf, servers die niet herstartten, een update tijdens een installatie).
- **Ringen in de tijd.** Elke ring begint een paar uur na de vorige, binnen hetzelfde weekend. Zo zie je een probleem op de testserver vóór de domeincontroller aan de beurt is, en is alles klaar voor maandag.
- **Alleen ingrijpen als het nodig is.** De technicus hoeft niet elke server na te kijken. Hij krijgt een mail per server en grijpt alleen in bij een probleem. Geen mail is ook een signaal.
- **Scannen na het patchen.** De wekelijkse scan loopt na het patchweekend, zodat hij toont wat er echt nog openstaat.

**Voor de sector:**
- In mijn test vond VulScan op **Windows Server 2022** de ontbrekende updates niet. De Greenbone-feed waarop VulScan steunt, heeft voor Server 2022 veel minder controles (eigen telling: 2 tegen 96 voor Server 2019). Een MSP die alleen op de scanner vertrouwt, denkt dat zijn Server 2022-machines in orde zijn terwijl ze jaren achter kunnen staan. Daarom combineer ik de scanner met de updatestatus van Pulseway. Dit wil ik via B1TS melden aan RapidFire Tools.
- De manier van werken "script dat alleen kijkt + workflow die één stap doet + mail" is niet gebonden aan Pulseway. Het kan ook in andere RMM-tools.


De grenzen van de oplossing staan in [10. Overdracht en aanbevelingen](10-overdracht-en-aanbevelingen.md).
