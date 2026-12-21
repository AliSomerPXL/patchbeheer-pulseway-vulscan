# 7. Beveiliging

Een oplossing die updates installeert en servers herstart, heeft zelf ook risico's. Een beheertool heeft ook nog toegang tot veel klanten tegelijk: in 2021 verspreidde de ransomwaregroep REvil via de beheertool Kaseya VSA ransomware naar ongeveer 1.500 bedrijven. Daarom is de oplossing ontworpen met deze risico's in gedachten.

## Risico's en maatregelen

| Risico | Maatregel | Getest |
|---|---|---|
| Een workflow draait op **toestellen van klanten** (Pulseway is gedeeld) | Context altijd één toestel. Het script stopt als de server niet op de lijst staat of niet in het domein zit | ✅ STOP bij een onbekende server |
| Een update of herstart **tijdens de werkuren** | Alleen in het weekend, per ring. Doordeweeks antwoordt het script altijd WACHT | ✅ 56 controles op de echte servers |
| Een kapotte update legt **alle servers** tegelijk plat | Ringen: eerst testservers, dan RDS01, DC01 als laatste | ✅ startuur per ring |
| Patchen terwijl Windows **nog bezig** is | Wachten als de installer of TiWorker bezig is, en 10 minuten na het opstarten | ✅ gezien in de run van 17/12 |
| Een **eindeloze herstartlus** | Maximaal 6 herstarts per 24 uur, daarna STOP en mail | Ingebouwd in het script |
| **Schijf vol** tijdens een update | STOP bij minder dan 10 GB vrij. Aparte bewaking van de host (melding onder 20 GB) | ✅ script getest op de host |
| Een probleem wordt **niet opgemerkt** | Mail bij KLAAR en STOP. Geen mail = zelf kijken | ✅ KLAAR-mail ontvangen |
| Het **scanaccount** heeft adminrechten | Geen lokale of RDP-aanmelding, geen delegatie, firewallregels alleen vanaf de scanner | Ingesteld via GPO, gecontroleerd met RSOP |
| De scanner zegt dat **alles in orde** is terwijl dat niet zo is (Server 2022) | Pulseway als bron voor de updatestatus | ✅ onderzocht in mijn test |
| Een **open poort** bij de klant | Agent en scanner verbinden alleen uitgaand. Geen port forwarding, geen RDP naar buiten | ✅ geen regels naar binnen |
| Een **checkpoint** wordt als back-up gezien | Duidelijk afgesproken: een checkpoint staat op dezelfde server en is geen back-up | – |

## Afspraken bij het werken in een gedeelde beheertool

- Alleen eigen objecten aanmaken en wijzigen ("Stagiairs LAB", eigen map). Niets van klanten aanraken.
- Een nieuwe workflow staat standaard op **alle toestellen**: altijd op één toestel of groep zetten.
- Geen wachtwoorden, licentiecodes, mailadressen of klantnamen in documentatie of screenshots.
- Beheertools zoals Pulseway en VulScan horen MFA en rollen te hebben, zodat een gestolen account niet bij alle klanten binnenkomt. De accounts zijn van B1TS en worden door B1TS beheerd.

## Mensen bewust maken

**Voor de technici van B1TS:**
- Geen mail is geen goed nieuws: na elk weekend verwacht je per server een mail.
- Een scanner die niets vindt, bewijst niet dat er niets is.
- Een checkpoint is geen back-up.
- Werk in een gedeelde tool alleen in je eigen map.

**Voor de klant en zijn gebruikers** (tekst in de [handleiding](08-handleiding-b1ts.md), §7):
- Wanneer er gepatcht en herstart wordt, en dat ze hun werk moeten opslaan.
- Waarom updates belangrijk zijn: de meeste aanvallen misbruiken lekken waarvoor al een update bestaat.
- Problemen na een weekend meteen melden.
