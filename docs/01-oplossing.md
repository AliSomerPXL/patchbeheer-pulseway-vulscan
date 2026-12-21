# 1. De oplossing

## Het probleem

De meeste aanvallen, zoals ransomware, misbruiken lekken waarvoor al lang een update bestaat. Toch blijven servers vaak achter, omdat patchen tijd kost en een herstart de klant stoort. Een MSP zoals B1TS beheert veel klanten tegelijk: elke ring handmatig starten en opvolgen, is niet haalbaar.

## Het idee

1. **Automatisch patchen, maar voorzichtig.** Pulseway installeert de updates zelf, maar alleen in een afgesproken venster, in ringen, en pas na een controle.
2. **Achteraf controleren.** VulScan scant elke week wat er nog kwetsbaar is.
3. **Alleen ingrijpen als het nodig is.** De technicus krijgt een mail per server en grijpt alleen in als er iets misloopt.

## De onderdelen

| Onderdeel | Rol |
|---|---|
| **Pulseway** (RMM) | Agent op elke server. Patch-policies per ring, workflows die elke 3 uur het controlescript uitvoeren, mails |
| **Controlescript** (PowerShell) | Kijkt alleen en kiest één stap: WACHT, PATCH, HERSTART, STOP of KLAAR |
| **VulScan** (RapidFire Tools) | Scanner in het netwerk van de klant. Scant met aanmelding, elke week, en mailt bij ernstige bevindingen |
| **GPO Windows Update** | Windows installeert niets zelf: alleen Pulseway beslist |
| **Hyper-V-checkpoints** | Om terug te gaan als een grote patchronde misloopt |

## Het weekschema

| Wanneer | Wat |
|---|---|
| Vrijdag 18:00 | Ring 1 (testservers) mag patchen |
| Zaterdag 00:00 | Ring 2 (RDS01) mag patchen |
| Zaterdag 06:00 | Ring 3 (DC01) mag patchen |
| Zondag 15:00 | Geen nieuwe updates meer, alleen nog herstarten |
| Zondag 18:00 | Alleen nog melden: klaar, of "nog niet klaar" |
| Zondag 20:00 | VulScan scant alle servers |
| Maandag 07:00 | Mail van VulScan bij een bevinding met CVSS 7 of hoger |
| Maandag – vrijdag | Niets: geen updates, geen herstarts |

## Waarom ringen?

Een update die problemen geeft, merk je zo eerst op een testserver. Elke ring begint een paar uur na de vorige. De domeincontroller komt als laatste, want zonder domeincontroller kan niemand aanmelden.

## Waarom één stap per keer?

Een vaste patch-policy installeert op een vast uur, ook als de schijf vol is of Windows nog bezig is. Het controlescript kijkt eerst en doet dan **één** stap. Drie uur later kijkt het opnieuw. Zo past de oplossing zich aan: een server die twee herstarts nodig heeft, krijgt ze; een server die al bijgewerkt is, meldt meteen "klaar".

## Waarom Pulseway én VulScan?

Ze vullen elkaar aan:
- **Pulseway** vraagt rechtstreeks aan Windows Update welke updates ontbreken. Dat is betrouwbaar voor alle Windows-versies.
- **VulScan** ziet ook wat geen update is: zwakke instellingen, oude protocollen, open poorten. En het controleert apart of het patchen gelukt is.

Dat bleek nodig: in mijn test zag VulScan de ontbrekende updates op **Windows Server 2022** niet (zie [5. Wekelijks scannen](05-wekelijks-scannen.md)). Wie alleen naar de scanner kijkt, denkt dat alles in orde is terwijl dat niet zo is.
