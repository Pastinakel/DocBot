# DocBot — Gegevensbescherming en DPIA-screening

_Status: technisch concept met openstaande organisatorische invulpunten._

_Opgesteld: 2026-08-09._

_Onderzochte basis: `release/2.4-rc` (`AppVersion 2.4-rc.8`), uitgebracht als
DocBot `2.4` (stabiele release). Deze update verwerkt de sinds 2.3
doorgevoerde wijzigingen: een derde telemetrieveld `smsActions` (§3.8,
reeds aanwezig, ongewijzigd qua inhoud), de leesbevestiging-vóór-schrijven-
discipline voor de drie cumulatieve tellers (`docs/DECISIONS.md` D-063) en
de zichtbare, tijdelijke opslag-opnieuw-proberen/degraded-modus tijdens het
opstarten (D-063/D-064, zie §2/§9): zolang instellingen, hotstrings,
pakketkeuzes, snelkiesnummers of sms-standaardteksten nog niet zijn geladen,
is de bijbehorende functionaliteit zichtbaar en echt niet beschikbaar in
plaats van stilzwijgend op standaardwaarden te draaien — er wordt geen
nieuwe categorie persoonsgegevens verwerkt of verzameld. Een tijdens de
veldtest gevonden klembordleesfout (D-066, zie §3.1) is een technische
betrouwbaarheidsfix zonder wijziging aan welke klembordinhoud wordt gelezen
of verwerkt. De sidebar-logo-wijziging (D-065) en de startup-onboardingtips
zijn zuiver cosmetisch/UI en raken geen gegevensstroom.

_Dit document is geen juridisch advies, verwerkingsregister, goedgekeurde DPIA
of vervanging van het privacy- en informatiebeveiligingsdossier van de
gebruikende organisatie._

## 1. Doel en afbakening

Dit document beschrijft de persoonsgegevensstromen die uit de repository en
de huidige ziekenhuisinzet van DocBot blijken. Het legt vast:

- welke gegevens DocBot technisch verwerkt;
- uit welke bron zij komen en naar welke bestemming zij gaan;
- wat lokaal wordt opgeslagen of tijdelijk in geheugen staat;
- welke technische autorisatie- en beveiligingsmaatregelen zichtbaar zijn;
- welke organisatorische rollen, grondslagen, ontvangers en bewaartermijnen
  nog moeten worden vastgesteld;
- waarom een formele DPIA-screening door de verwerkingsverantwoordelijke en
  diens functionaris gegevensbescherming nodig is.

De intended purpose en uitgesloten medische toepassingen staan in
`docs/INTENDED_PURPOSE.md`. De voorlopige MDR- en normenbeoordeling staat in
`docs/REGULATORY_ASSESSMENT.md`.

`OPENSTAAND` betekent dat het antwoord niet betrouwbaar uit de repository kan
worden afgeleid en door de verantwoordelijke organisatie moet worden
ingevuld. Een openstaand veld is geen bewijs dat geen maatregel of afspraak
bestaat.

## 2. Systemen en opslaglocaties

### 2.1 DocBot en Windows

DocBot draait als gecompileerde AutoHotkey v2-applicatie binnen het
Windows-account van de medewerker. De applicatie gebruikt:

- Windows Documents, mogelijk door OneDrive beheerd, voor gebruikersgegevens;
- LocalAppData voor diagnostiek en uitgepakte pakketcache;
- het Windows-klembord voor telefoonnummerdetectie;
- de actieve applicatie voor hotstringuitvoer;
- het tijdelijke Windows-pad voor losse probleemrapportbestanden (geen ZIP).

### 2.2 Persistente gebruikersbestanden

Afhankelijk van het releasekanaal staan deze bestanden onder
`%MyDocuments%\DocBot`, `DocBot-test` of `DocBot-dev`:

| Bestand | Inhoud | Mogelijke persoonsgegevens |
| --- | --- | --- |
| `settings.ini` | Instellingen, installatie-ID en gebruikstellers | Installatie-ID en gebruiksstatus van een medewerker/installatie |
| `hotstrings.json` | Persoonlijke afkortingen en vervangteksten | Mogelijke persoonsgegevens van de medewerker, zoals naam, telefoonnummer of e-mailadres; klinische tekst is generiek en niet patiëntgebonden |
| `package-settings.json` | Pakketstatussen en conflictkeuzes | Normaal geen directe persoonsgegevens |
| `toetsreeksen.json` | Toetsreeksen: naam, sneltoets, programmanaam van de gekozen applicatie (bijv. `winword.exe`), toetsstappen, pauze en actiefstatus (§3.4b) | Normaal geen persoonsgegevens; de naam is vrije tekst van de medewerker en is niet bedoeld voor patiëntgegevens |
| `speeddial.json` (alleen tot de eenmalige overzetting naar het register, §2.2b) | Namen, nummers en actiefstatus | Persoons-, medewerker- of organisatienummers |
| `telefonie-backup.json` | Reservekopie van de telefonie-instellingen uit het register (§2.2b): Belactie, gekozen SMS-pagina, snelkiesnummers en standaardteksten per SMS-pagina | Zelfde als bij snelkiesnummers en SMS-standaardteksten hieronder |
| `sms-default-texts.json` (alleen tot de eenmalige overzetting naar het register, §2.2b) | Door de medewerker ingestelde standaardtekst per SMS-pagina | Vrije tekst; kan persoonsgegevens van de medewerker bevatten (zoals naam of contactgegevens in een vaste afsluiting), niet bedoeld voor patiëntidentificerende inhoud (zie §3.3) |

Schrijfroutines gebruiken waar geïmplementeerd tijdelijke bestanden,
validatie en `.bak`-back-ups. DocBot richt geen eigen versleuteling of
expliciete bestands-ACL's in; toegang berust op Windows, het gebruikersprofiel,
OneDrive en organisatorisch werkplekbeheer.

### 2.2b Windows-register

| Locatie | Inhoud | Reden voor deze locatie |
| --- | --- | --- |
| `HKCU\Software\DocBot` (of `DocBot-test`/`DocBot-dev`), waarde `SessionCookie` | De sessiecookie van de telefonieserver (§3.2) | Wordt, anders dan de bestanden in §2.2, synchroon met het Windows-profiel geladen — beschikbaar vóór OneDrive zelf start, dus zonder de "nog niet gehydrateerde cloud-placeholder"-vertraging die `%MyDocuments%` in deze omgeving kan hebben (zie `docs/DECISIONS.md` D-067) |
| Dezelfde sleutel, waarden `CallAction` en `SmsCallActionTitle` | De gekozen Belactie (cijfer 0–3) en de titel van de gekozen sms-pagina; voorkeursinstellingen, geen persoonsgegevens | Zelfde reden: de eigen Belactie blijft zo ook bij een OneDrive-storing beschikbaar (zie `docs/DECISIONS.md` D-075). Stond voorheen in `settings.ini` en wordt daaruit eenmalig overgezet |
| Dezelfde sleutel, waarde `SpeedDial` | Snelkiesnummers: namen, nummers en actiefstatus (als JSON-document) | Zelfde reden: snelkiesnummers blijven zo ook bij een OneDrive-storing beschikbaar (zie `docs/DECISIONS.md` D-078). Kan persoons-, medewerker- of organisatienummers bevatten (§3.5). Stond voorheen in `speeddial.json`; dat bestand wordt na de eenmalige overzetting verwijderd |
| Dezelfde sleutel, waarde `SmsDefaultTexts` | Standaardtekst per SMS-pagina (als JSON-document) | Zelfde reden (D-078). Vrije tekst; kan persoonsgegevens van de medewerker bevatten, niet bedoeld voor patiëntidentificerende inhoud (§3.3). Stond voorheen in `sms-default-texts.json`; dat bestand wordt na de eenmalige overzetting verwijderd |

Toegang berust, net als bij §2.2, uitsluitend op Windows en het
gebruikersprofiel; DocBot voegt geen aanvullende registerbeveiliging toe.
DocBot leest deze waarden alleen uit het register, maar houdt er een
reservekopie van bij in `telefonie-backup.json` in de gebruikersmap op
OneDrive (§2.2), zodat ze na een reset van de Ivanti-personalisatie
automatisch terugkomen (`docs/DECISIONS.md` D-079).
In deze omgeving reist `HKCU` via Ivanti met de gebruiker mee naar een
andere werkplek, net als de bestanden in §2.2 via OneDrive.

### 2.3 LocalAppData en tijdelijke bestanden

| Locatie | Inhoud | Technische begrenzing/verwijdering |
| --- | --- | --- |
| `%LocalAppData%\DocBot\debug.log` | Centraal geredigeerde diagnostiek | Rotatie boven circa 2 MB naar één `.oud`-bestand; regels ouder dan zeven dagen worden sinds `docs/DECISIONS.md` D-044 automatisch verwijderd (bij opstart en daarna dagelijks), uit zowel het actieve als het `.oud`-bestand |
| `%LocalAppData%\DocBot\<tijdelijk uitgebreid log>` | Ongeredigeerde diagnostiek tijdens toegestane sessie | Verwijderd bij afsluiten, nieuwe sessie en na succesvolle rapportvoorbereiding; een bestand dat door een crash/geforceerd afsluiten wordt achtergelaten, ruimt DocBot sinds D-044 uiterlijk na zeven dagen automatisch op |
| `%TEMP%\DocBot_diagnose_<tijdstip>\` | Losse bestanden: beschrijving, standaardlog en optioneel uitgebreid log | Verwijderd na een geverifieerde Outlook-bijlage; bij de handmatige fallback expliciet gevraagd (standaard "Nee"); een vergeten map wordt sinds D-044 uiterlijk na zeven dagen automatisch opgeruimd |
| `%LocalAppData%\DocBot[-dev]\packages` | Uitgepakte ingebouwde pakketten | Pakketinhoud, normaal geen gebruikers- of patiëntgegevens |

## 3. Gegevensstromen

### 3.1 Klembord en telefoonnummerdetectie

**Doel:** een gekopieerd telefoonnummer herkennen en de gekozen bel- of
SMS-actie uitvoeren.

**Feitelijke stroom:**

```text
Windows-klembord
  -> DocBot leest nieuwe klembordinhoud lokaal
  -> technische validatie/normalisatie
  -> geen geldig nummer: geen verdere telefoonactie
  -> gekopieerd terwijl TeleQ het voorgrondvenster was: negeren
  -> geldig nummer: tijdelijk in State["IPT"]["ClipBoardNumber"]
       -> negeren / bevestigingsvenster / direct bellen / keuze bellen-SMS
```

DocBot controleert eerst het wijzigingsnummer van het Windows-klembord en
leest bij een wijziging de inhoud, sinds 2.4 met een korte vertraging en
enkele herpogingen (`docs/DECISIONS.md` D-066), om te bepalen of deze een
ondersteund telefoonnummer is. Daardoor wordt technisch kortstondig ook
klembordtekst gelezen die uiteindelijk geen telefoonnummer blijkt te zijn.
DocBot slaat die niet-herkende inhoud niet bewust op of extern door.

Om een nummer dat vanuit TeleQ wordt gekopieerd (om in HiX op te zoeken) te
kunnen negeren, leest DocBot bij iedere klembordwijziging lokaal de
procesnaam en venstertitel van het voorgrondvenster (`docs/DECISIONS.md`
D-072). Die worden alleen vergeleken en niet opgeslagen, gelogd of
verzonden; de standaardlog vermeldt alleen dát een nummer uit TeleQ werd
genegeerd, zonder het nummer. Een TeleQ-nummer komt daardoor niet in
`State["IPT"]["ClipBoardNumber"]` terecht en gaat naar geen enkele
ontvanger.

**Gegevens:** Nederlandse externe telefoonnummers, interne viercijferige
nummers en kortstondig de onderzochte klembordinhoud.

**Betrokkenen:** patiënten, medewerkers, contactpersonen en andere personen
van wie een nummer wordt gekopieerd.

**Lokale bewaring:** een herkend nummer blijft tijdens het proces in de
IPT-statusmap in geheugen. Er is geen eigen persistente telefoonnummerdatabase
voor klembordnummers.

**Ontvangers:** geen bij negeren; interne telefonieserver bij bellen; de
geconfigureerde SMS-webapplicatie bij SMS-assistentie.

**Organisatorische vastlegging:** het doel is het ondersteunen van door
medewerkers geïnitieerde patiënt-, medewerker- en zakelijke communicatie door
een gekopieerd telefoonnummer technisch te herkennen en naar de gekozen
telefonie- of SMS-route te leiden. De definitieve AVG-grondslag wordt
overgenomen van de bestaande verwerking voor patiëntcommunicatie/interne
telefonie en moet door de verwerkingsverantwoordelijke en FG worden bevestigd,
inclusief artikel 9 AVG wanneer de zorgcontext gezondheidsinformatie oplevert.
Patiënten en contactpersonen worden geïnformeerd via de privacyverklaring van
de gebruiksorganisatie; medewerkers worden aanvullend geïnformeerd over de
lokale klembordcontrole en mogelijke directe belactie. DocBot wordt als
systeem/hulpmiddel gekoppeld aan de relevante verwerking in het
verwerkingsregister.

**Huidige geheugenduur:** het herkende telefoonnummer wordt onmiddellijk uit
de centrale IPT-status gewist zodra de actuele actie is overgedragen,
afgerond of geannuleerd: na bellen, na sms-actie, bij annuleren, bij sluiten
van het bevestigingsvenster (ook via het systeemkruisje) en wanneer geen
belactie is geconfigureerd. Zolang een bevestigingsvenster nog openstaat,
kan één volgend herkend nummer het venster met het vorige, nog niet
afgehandelde nummer bovendien vervangen in plaats van daar ongemerkt onder
te blijven liggen — DocBot toont zo nooit meer dan één, altijd het meest
recente, te bevestigen nummer tegelijk. Deze momenten worden met een
geschoonde regel (zonder het nummer zelf) in de standaardlog vastgelegd, dus
buiten die momenten blijft er geen herkend nummer in de centrale status
achter.

**OPENSTAAND:** bevestiging door de verwerkingsverantwoordelijke en FG van de
exacte grondslag, de gebruikte privacyverklaring en de naam of het nummer van
de verwerking in het verwerkingsregister.

### 3.2 Interne telefonie

**Doel:** telefoon koppelen, telefoniestatus ontvangen en een gekozen nummer
laten bellen.

DocBot verstuurt POST-aanvragen naar lokaal geconfigureerde registratie-,
event- en bel-endpoints. Een belnummer staat als queryparameter in de URL van
de POST-aanvraag. Serverresponsen kunnen koppel- of toestelgegevens en
statusmeldingen bevatten. De standaardlog schermt URL's, telefoon- en interne
nummers en responsinhoud af; tijdens expliciet ingeschakelde uitgebreide
logging kunnen oorspronkelijke waarden in het tijdelijke log komen.

| Onderdeel | Vastgesteld uit repository | OPENSTAAND |
| --- | --- | --- |
| Ontvanger | Lokaal geconfigureerde interne telefonieserver | Juridische entiteit, beheerder en eventuele verwerker |
| Transport | Protocol volgt `IPTConfig["URL"]`; `ValidateLocalConfiguration()` weigert sinds `docs/DECISIONS.md` D-043 een niet-HTTPS `Telephony.BaseUrl` bij het opstarten | Productie-TLS-versie, certificaatcontrole en netwerksegmentatie op de beheerde werkplek nog bevestigen |
| Authenticatie | Geen applicatie-eigen credential (geen API-key/token/certificaat); technisch `sid`-veld wordt gebruikt. Bevestigd door de serverbeheerder (`docs/DECISIONS.md` D-059, 2026-08-26): netwerksegmentatie (ziekenhuis-LAN/VPN) is de bedoelde authenticatiegrens, geen aanvullende credential vereist, geen reverse proxy met extra afdwinging | Misbruikbeveiliging/monitoring aan serverzijde binnen dat segmentatiemodel blijft een organisatorisch (niet-DocBot-code) vraagstuk |
| Serverlogging | Niet zichtbaar in repository | Inhoud, toegang, bewaartermijn en verwijdering |
| Doorgifte buiten EER | Niet zichtbaar | Bevestigen dat geen doorgifte plaatsvindt, of grondslag/waarborgen vastleggen |

DocBot weigert sinds `docs/DECISIONS.md` D-043 een lokale telefonieconfiguratie
met een `http://`-`BaseUrl` al bij het opstarten. Dit is applicatieniveau-
afdwinging; de productie-TLS-configuratie (hostnaam, certificaatketen,
TLS-versie, poort) en serverauthenticatie op de beheerde Windows-werkplek
moeten nog afzonderlijk worden bevestigd (zie `docs/TODO.md`). Tot die
bevestiging blijft transportbeveiliging in productie een openstaand punt,
ook al kan een niet-HTTPS-configuratie DocBot zelf niet meer laten starten.

**Persistente sessiecookie:** de telefonieserver stuurt een sessiecookie
(`JDMWEBCOOKIE`) mee die de koppeling tussen DocBot en een toestelnummer
identificeert. DocBot bewaart deze cookiewaarde persistent in het
Windows-register onder `HKCU\Software\DocBot` (of `DocBot-test`/`DocBot-dev`
voor niet-stabiele releasekanalen), zodat een bestaande koppeling een
herstart van DocBot of de Windows-sessie overleeft — bevestigd met een
los diagnosescript (`tests/CookiePersistenceProbe.ahk`, zie
`docs/DECISIONS.md` D-067) inclusief een volledige Windows-herstart. Er
wordt geen ander gegeven dan deze technische cookiewaarde bewaard; geen
telefoon- of toestelnummer, geen naam. De registerwaarde blijft bestaan
tot de volgende sessiecookie deze overschrijft of het Windows-profiel
wordt verwijderd — zie ook paragraaf 7.

### 3.3 SMS-assistentie via Edge

**Doel:** een Nederlands mobiel nummer in een door de gebruiker gekozen
SMS-webpagina invullen.

DocBot activeert of opent een lokaal geconfigureerde Edge-pagina, zoekt het
telefoonveld via UI Automation en vult het nummer in. JavaScript is een
fallback. Is voor de gekozen pagina ook een tekstveld geconfigureerd
(`TextFieldId`) en heeft de medewerker daar zelf een standaardtekst voor
ingesteld, dan vult DocBot na het telefoonnummer op dezelfde manier
best-effort ook dat berichtveld. DocBot maakt en verzendt zelf geen
SMS-bericht; het vullen van het berichtveld is nog steeds alleen een
vooraf ingevulde suggestie die de medewerker zelf controleert en al dan niet
verzendt.

**Gegevens:** mobiel telefoonnummer, technische paginatitel, URL, veld-ID en,
indien ingesteld, de door de medewerker zelf opgestelde standaardtekst voor
het berichtveld.

**Ontvanger:** de geconfigureerde SMS-webapplicatie en de organisatie of
leverancier die deze beheert.

**Transport:** `ValidateSmsCallActionItem()` weigert sinds `docs/DECISIONS.md`
D-043 elke `SmsCallAction.Url` die niet met `https://` begint al bij het
opstarten van DocBot. Een lokaal geconfigureerde HTTP-pagina kan daardoor niet
meer worden geopend of met een telefoonnummer worden gevuld.

**Bewaring door DocBot:** het telefoonnummer zelf krijgt geen afzonderlijke
persistente SMS-opslag (zie hierboven). De optionele standaardtekst voor het
berichtveld is wél persistent: die staat, per SMS-pagina, in het
Windows-register (waarde `SmsDefaultTexts`, §2.2b; voorheen
`sms-default-texts.json` in het gebruikersprofiel, §2.2), tot de medewerker
die zelf wijzigt of verwijdert. Die opslag is functioneel vergelijkbaar met
`hotstrings.json`: net als bij hotstrings (§3.4, D-045) is patiëntidentificerende
of patiëntspecifieke inhoud niet beoogd als standaardtekst en controleert
DocBot de inhoud van het vrije tekstveld niet automatisch; de medewerker
blijft zelf verantwoordelijk voor wat daar wordt opgeslagen. Bij uitgebreide
logging kunnen nummer- of technische foutdetails, en bij een mislukte
tekstinvulling ook technische details over die mislukking, tijdelijk worden
vastgelegd.

**Naam en rol leverancier:** de SMS-webapplicatie wordt geleverd als
[Enovation Funatic](https://enovationgroup.com/nl/enovation-funatic/).
Enovation presenteert `enovation funatic` als patiëntenportaal en beschrijft
Funatic als onderdeel van Enovation Group. De openbare
[privacyverklaring van Enovation](https://enovationgroup.com/wp-content/uploads/ENO_NL_Privacy_Statement.pdf)
noemt Funatic B.V. als Nederlandse groepsentiteit en vermeldt dat Enovation
Group bij de uitvoering van producten en diensten als verwerker optreedt. De
gebruiksorganisatie bepaalt het doel van de patiëntcommunicatie en is daarom
voorlopig aangemerkt als verwerkingsverantwoordelijke; Funatic/Enovation is
voorlopig aangemerkt als verwerker voor zover zij het telefoonnummer en de SMS
uitsluitend in opdracht verwerkt. Controleer in de overeenkomst of Funatic
B.V. inderdaad de contractpartij is en of de feitelijke dienstverlening met
deze rolverdeling overeenkomt.

**Verwerkersovereenkomst:** niet aangetroffen in de repository. De algemene
privacyverklaring van Enovation bevestigt dat de groep bij dienstverlening als
verwerker kan optreden, maar toont niet aan dat voor deze specifieke
SMS-dienst een geldige verwerkersovereenkomst met de gebruiksorganisatie is
gesloten. Controleer minimaal de juiste juridische entiteit, onderwerp en
duur, aard en doel, gegevenscategorieën, betrokkenen, geheimhouding,
beveiligingsmaatregelen, subverwerkers, incidentmelding, auditrechten,
teruggave/verwijdering en internationale doorgiften.

**Browser- en serverlogging:** DocBot activeert een bestaande Edge-sessie of
opent de geconfigureerde URL. De SMS-webapplicatie kan daardoor het
gebruikersaccount, IP-adres, tijdstip, browser-/apparaatgegevens en technische
gebeurtenissen verwerken. DocBot verstuurt de SMS niet. Bij de
JavaScriptfallback worden wel expliciet `input`- en `change`-events
gegenereerd; ook bij UI Automation kan de webapplicatie op een veldwijziging
reageren. Daarom kan niet worden aangenomen dat het telefoonnummer pas na de
uiteindelijke verzendknop de browser of server bereikt. Welke client- en
serverlogs werkelijk ontstaan is buiten de repository niet zichtbaar.

**Cookies en lokale opslag:** DocBot plaatst of leest zelf geen cookies,
localStorage of sessionStorage van de SMS-pagina. De pagina draait binnen het
bestaande Edge-profiel en kan eigen sessiecookies, browseropslag, cache en
eventuele analysetechnologie gebruiken. DocBot wist deze gegevens niet.
Cookiebeleid, noodzakelijkheid, levensduur en eventuele tracking moeten bij de
daadwerkelijke dienst worden vastgesteld.

**Autorisaties:** DocBot gebruikt de reeds actieve Windows- en Edge-context en
beheert geen eigen account voor de SMS-dienst. Authenticatie en autorisatie
worden dus bepaald door de beheerde Windows-werkplek, het Edge-profiel en de
SMS-webapplicatie. DocBot controleert de rechten van de gebruiker niet opnieuw
en herkent het doelvenster hoofdzakelijk aan `WindowTitle`; daarna zoekt het
veld via het geconfigureerde `FieldId`. Leg vast welke medewerkers toegang
hebben, hoe toegang wordt toegekend en ingetrokken, of MFA wordt gebruikt en
hoe toegang periodiek wordt beoordeeld.

**Bewaartermijn:** DocBot maakt geen eigen persistente SMS-database. Het
herkende nummer blijft volgens paragraaf 3.1 wel in de centrale IPT-status in
geheugen totdat een volgend geldig nummer wordt herkend of DocBot afsluit. Het
nummer kan daarnaast in het ingevulde browserveld blijven staan totdat de
pagina dit wist, het veld wordt overschreven of de sessie wordt beëindigd.
Tijdelijke uitgebreide logging en probleemrapportage volgen paragraaf 3.7.
Bewaring in browser-, server-, verzend-, audit- en back-uplogs is onbekend en
moet contractueel en technisch worden vastgesteld.

**TLS-eisen:** DocBot weigert sinds `docs/DECISIONS.md` D-043 een niet-HTTPS
`SmsCallAction.Url` al bij het opstarten. De browser voert bij HTTPS
daarnaast de normale certificaatcontrole uit en de DocBot-code bevat geen
bewuste omzeiling daarvan. Vereist beleid: uitsluitend `https://`, geen
HTTP-fallback of genegeerde certificaatfouten, een passende TLS-versie en
cipherconfiguratie, een geldig certificaat voor de productiehost en beheer
van certificaatvernieuwing. Deze eisen moeten na implementatie op de
beheerde Windows-werkplek worden getest.

**Doorgifte buiten de EER:** niet uit de repository vast te stellen. De
algemene privacyverklaring van Enovation sluit doorgiften buiten de EER niet
uit en beschrijft in algemene zin het gebruik van adequaatheidsbesluiten of
EU-modelbepalingen. Dit bewijst niet dat bij de Funatic-SMS-dienst een
doorgifte plaatsvindt. Controleer de productie- en back-uplocaties,
supportlocaties, subverwerkers en remote toegang. Bij doorgifte buiten de EER
moeten het toepasselijke mechanisme en de aanvullende waarborgen volgens
hoofdstuk V AVG voor deze dienst worden vastgelegd.

**Informatie aan betrokkenen:** de privacyinformatie van de
gebruiksorganisatie moet beschrijven dat het telefoonnummer voor
patiëntcommunicatie in een SMS-webapplicatie kan worden ingevuld, met welk
doel en op welke grondslag, welke leverancier/categorie ontvanger betrokken
is, hoe lang gegevens worden bewaard, of doorgifte buiten de EER plaatsvindt
en welke rechten de betrokkene heeft. De gebruikersinstructie voor medewerkers
moet daarnaast duidelijk maken dat DocBot alleen het nummer invult, dat de
gebruiker nummer en bericht controleert en dat de gebruiker de SMS zelf
verzendt.

**OPENSTAAND:** bevestig de exacte contractpartij binnen Enovation Group en de
AVG-rol in de overeenkomst, de getekende verwerkersovereenkomst, subverwerkers
en hostinglocaties, feitelijke browser- en serverlogging, cookies/opslag,
autorisatiematrix, concrete bewaartermijnen, productie-TLS-configuratie,
eventuele doorgifte buiten de EER en de gebruikte privacy- en
gebruikersinformatie.

### 3.4 Hotstrings en pakketinhoud

**Doel:** door de gebruiker gekozen tekst in de actieve applicatie invoegen.

Persoonlijke hotstrings worden in lokale JSON opgeslagen. Ingebouwde pakketten
komen uit versiebeheer en worden lokaal uitgepakt. Bij uitvoering stuurt
DocBot de vervangtekst naar de actieve applicatie. Hotstringuitvoer gebruikt
niet het Windows-klembord.

**Gegevens:** afkorting, vervangtekst, pakketkeuze en optioneel datum/tijd.
Vervangteksten zijn bedoeld als generieke, herbruikbare formuleringen. Zij
kunnen persoonsgegevens van de medewerker bevatten, zoals een naam,
telefoonnummer, e-mailadres of ondertekening. Klinische formuleringen zoals
`geen afwijkingen` of `Op {{datum}} zag ik uw patiënt` beschrijven geen
geïdentificeerde of identificeerbare patiënt en zijn daardoor op zichzelf geen
patiënt- of gezondheidsgegevens.

Patiëntidentificerende of patiëntspecifieke informatie is niet beoogd als
inhoud van `hotstrings.json` en hoort daar niet in te worden opgeslagen. Het
vrije `Replacement`-veld bevat momenteel geen technische controle die dit
afdwingt; naleving berust daarom op gebruikersinstructie en organisatorisch
beleid.

**Ontvanger:** de actieve applicatie en het actieve veld; in de huidige
ziekenhuisomgeving kan dit een EPD zijn.

**Bewaring en opslag:** persoonlijke hotstrings blijven bestaan tot de
gebruiker ze wijzigt of verwijdert, het profiel wordt verwijderd of een
organisatorische beheeractie plaatsvindt. `.bak`-bestanden kunnen een eerdere
versie bevatten. In de huidige beheerde werkomgeving wordt de map Documenten,
en daarmee de gebruikersgegevens van DocBot, opgeslagen in de OneDrive-omgeving
van de organisatie. De organisatie die de werkplek en OneDrive-omgeving
aanbiedt, bepaalt daarom grotendeels de bewaartermijn en het beleid voor
retentie, back-ups en verwijdering. DocBot stelt hiervoor zelf geen maximale
termijn in.

**Autorisatie:** het Windows-account kan de eigen bestanden binnen de
organisatorische OneDrive-omgeving benaderen. Bij uitdiensttreding blokkeert de
organisatie de toegang van de medewerker tot deze gegevens via het
werkplek-/accountbeheer. DocBot beheert dit toegangsproces niet en controleert
niet of de juiste patiënt, applicatie of het juiste veld actief is. Blokkering
van gebruikerstoegang betekent niet noodzakelijk dat de bestanden en back-ups
direct worden verwijderd; daarvoor geldt het retentie- en verwijderbeleid van
de organisatie.

De gebruikersinstructie die patiëntidentificerende en patiëntspecifieke
hotstringinhoud uitsluit, staat sinds `docs/DECISIONS.md` D-045 in DocBot
zelf: een Help-sectie ("Wat mag ik wel en niet in een hotstring zetten?")
en een altijd zichtbare hint op de Tekstvervanging-pagina, met een
bijbehorende samenvatting in `README.md`. Eigenaarschap en periodieke
review van de inhoud liggen bij de projecteigenaar; er is bewust geen
aparte organisatorische onboarding voor dit onderwerp, de in-product
instructie is bedoeld om dit zelf af te dekken.

**OPENSTAAND:** concrete organisatorische bewaartermijnen voor het actieve
OneDrive-profiel en back-ups, moment en wijze van definitieve verwijdering na
uitdiensttreding, herbeoordeling van toegang bij functiewijziging,
inhoudseigenaarschap van medische pakketten en toepasselijke grondslag voor
eventuele medewerkergegevens.

### 3.4b Toetsreeksen

Een toetsreeks speelt op een sneltoets van de medewerker een vaste reeks
toetsen af in één, door de medewerker gekozen applicatie
(`docs/DECISIONS.md` D-081). Hiervoor geldt:

- DocBot leest geen scherminhoud, venstertitels, dossiergegevens of
  klembordinhoud uit de applicatie en verzendt niets naar buiten. Er
  ontstaat geen nieuwe gegevensstroom en geen nieuwe ontvanger.
- Opgeslagen wordt alleen wat de medewerker zelf instelt, in
  `toetsreeksen.json` in de gebruikersmap (§2.2): naam, sneltoets,
  programmanaam van de applicatie, toetsstappen, pauze en actiefstatus. Er
  wordt geen venstertitel bewaard, omdat die patiëntgegevens kan bevatten.
- Bij het kiezen van de applicatie toont DocBot de programmanamen van de
  geopende vensters. Venstertitels worden daarbij alleen gebruikt om lege
  hulpvensters over te slaan en worden niet bewaard of gelogd.
- Het standaardlog vermeldt per afgespeelde reeks alleen de interne ID, de
  programmanaam en het aantal stappen, en waarom een reeks eventueel werd
  gestopt of overgeslagen. Wordt een sneltoets ingedrukt terwijl een ander
  programma actief is, dan vermeldt het log de sneltoets en de
  programmanaam van dat actieve programma (hoogstens één regel per
  seconde), nooit de venstertitel. Namen van reeksen en toetsstappen worden niet
  gelogd.
- Telemetrie verandert niet: toetsreeksen worden niet geteld of verzonden.

De meegeleverde standaardreeksen (in de broncode) bevatten geen
persoonsgegevens.

### 3.5 Snelkiesnummers en instellingen

**Doel:** persoonlijke of organisatorische snelkiesacties en functionele
voorkeuren bewaren.

Snelkiesnamen en nummers staan in het Windows-register (waarde `SpeedDial`,
§2.2b; voorheen `speeddial.json`, zie `docs/DECISIONS.md` D-078).
Instellingen, telemetrie-identificatie en gebruikstellers staan in
`settings.ini`.

**Toegestane inhoud:** snelkiesitems mogen namen of functionele omschrijvingen
en telefoonnummers bevatten die passen binnen normaal telefoongebruik van de
organisatie. Het onderscheid tussen een zakelijk nummer en een nummer dat bij
een natuurlijke persoon hoort, is daarbij niet op zichzelf bepalend; het doel
en het geldende organisatiebeleid bepalen of opslag is toegestaan. DocBot
controleert de aard of herkomst van een ingevoerd nummer niet. De gebruiker
blijft verantwoordelijk voor gebruik binnen de organisatorische afspraken.

**Ontvangers en autorisatie:** primair de medewerker die met het Windows-account
werkt. In de huidige beheerde werkomgeving staat `settings.ini` in de
organisatorische OneDrive-omgeving en reizen de snelkiesnummers in het
register (`HKCU`) via Ivanti met het gebruikersprofiel mee; een reservekopie
staat in `telefonie-backup.json` op OneDrive. Toegang door
beheerders en andere bevoegde medewerkers wordt bepaald door het werkplek-,
account- en OneDrive-beleid van de organisatie; DocBot kent zelf geen
beheerderstoegang toe.

**Bewaring, back-up en verwijdering:** de organisatie die de werkplek en
OneDrive-omgeving aanbiedt, bepaalt de bewaartermijn, back-uptermijn en
verwijdering van het gebruikersprofiel. Bij uitdiensttreding wordt de toegang
van de medewerker via het organisatorische accountbeheer geblokkeerd. DocBot
verwijdert de bestanden op dat moment niet zelfstandig. Definitieve
verwijdering van het actieve profiel en kopieën in back-ups volgt het beleid
van de organisatie.

Voor de telefonie-instellingen in het register (§2.2b) geldt aanvullend:
de werkplek gebruikt een niet-persistent profiel en Ivanti bewaart alles wat
DocBot in het register schrijft direct, ongeacht de buildvorm. Een reset van
de Ivanti-personalisatie wist deze waarden (snelkiesnummers,
sms-standaardteksten en Belactie); DocBot zet ze daarna terug uit de
reservekopie `telefonie-backup.json` op OneDrive. Die reservekopie valt
onder hetzelfde OneDrive-bewaar- en verwijderbeleid als de overige bestanden
in §2.2 (zie `docs/DECISIONS.md` D-078/D-079).

**OPENSTAAND:** leg de concrete organisatorische termijnen voor bewaring,
back-ups en definitieve verwijdering vast en verwijs naar het toepasselijke
werkplek-/OneDrive-beleid en de regeling voor beheerderstoegang.

### 3.6 Standaarddiagnostiek

**Doel:** technische storingen onderzoeken zonder standaard gevoelige inhoud
te bewaren.

De standaardlog:

- vervangt gebruikers- en computernaam;
- schermt lokale en netwerkpaden af;
- schermt URL's en herkenbare telefoon-/interne nummers af;
- neemt bepaalde gestructureerde inhoud en serverresponses niet op;
- legt van telefonie-events alleen de eventnaam, de berichtlengte, de
  lengtes van cijferreeksen en of een toestel- of koppelnummer werd herkend
  vast, en bij een onleesbaar antwoord alleen technische kenmerken
  (lengte, `Content-Type`, `Content-Encoding`, de XML-foutmelding); nooit
  de berichttekst of de nummers zelf;
- kapt individuele geschoonde teksten boven 2.000 tekens af;
- roteert `debug.log` boven circa 2 MB naar `debug.log.oud`;
- verwijdert regels ouder dan zeven dagen automatisch uit zowel `debug.log`
  als `debug.log.oud` (`docs/DECISIONS.md` D-044).

De applicatie verwijdert historische logs met een ouder, mogelijk
ongeredegeerd formaat bij initialisatie.

**Bewaring:** de standaardlog wordt op bestandsgrootte geroteerd (circa
2 MB) én sinds D-044 op ouderdom opgeschoond: `PruneExpiredDebugLogEntries()`
verwijdert individuele regels ouder dan zeven dagen, op basis van de
tijdstempel van de regel zelf. Dit draait bij opstart en daarna dagelijks,
zodat een langdurig actieve sessie niet op een herstart hoeft te wachten.

**Ontvangers en autorisatie:** de lokale gebruiker kan de standaardlog op de
eigen werkplek benaderen. Tijdens de huidige opstartfase is de enige
ontwikkelaar de enige ontvanger wanneer de gebruiker een probleemrapport met
diagnostiek per e-mail verzendt. De ontwikkelaar ontvangt deze rapporten via
het eigen, door de organisatie beheerde Outlook-account. DocBot gebruikt geen
afzonderlijk uploadendpoint voor support; de gebruiker controleert en
verzendt het Outlook-bericht zelf.

**Bewaring na verzending:** de ontwikkelaar heeft in Outlook een speciale map
voor diagnostiek ingericht. Diagnostische berichten ouder dan zeven dagen
worden daar automatisch verwijderd. Of verwijderde berichten daarna nog in
herstelvoorzieningen, archieven of back-ups worden bewaard, volgt het
Microsoft-/mailboxbeleid van de organisatie.

**OPENSTAAND:** leg de beveiliging en eventuele aanvullende retentie van het
organisatorische mailtransport vast; leg vast dat er bij afwezigheid geen
waarneming is; en beoordeel de ontvangerconfiguratie opnieuw wanneer de
enige ontwikkelaar van functie wijzigt of uit dienst treedt. De automatische
lokale verwijdering van logregels ouder dan zeven dagen is geïmplementeerd en
op een beheerde Windows-werkplek/compiled build gevalideerd (D-044).

### 3.7 Uitgebreide logging en probleemrapportage

**Doel:** een door de gebruiker gereproduceerd technisch probleem onderzoeken.

Uitgebreide logging vereist een expliciet aangevinkt toestemmingsvak. Deze
toestemming is een technische gebruikershandeling en is niet zonder nadere
beoordeling de AVG-grondslag voor de verwerking.

Tijdens de sessie kunnen onder meer volledige telefoonnummers, URL's,
serverresponses, gebruikte hotstringtriggers en vervangteksten en SMS/UIA-
details worden vastgelegd. De telemetriewebhook blijft geredigeerd.

Bij afronding zet DocBot in `%TEMP%` een rapportmap klaar met losse
bestanden (geen ZIP):

- `probleemrapport.txt` met versie, tijd, gebruikersbeschrijving en indicatie
  of uitgebreide logging is gebruikt;
- de standaardlog wanneer beschikbaar;
- het uitgebreide log wanneer gekozen en beschikbaar.

`settings.ini`, `hotstrings.json`, pakketconfiguratie en lokale
configuratiebestanden worden niet toegevoegd. Het uitgebreide log wordt
verwijderd volgens de beschreven sessielogica. De bestanden worden los aan
een Classic-Outlook-concept gekoppeld, of de map wordt in Verkenner geopend
voor handmatige toevoeging. De gebruiker verzendt het e-mailbericht zelf.
(Eerdere versies bouwden hier een ZIP via de Explorer-shellextensie
"Compressed (zipped) Folders"; die bleek op sommige beheerde werkplekken
onbetrouwbaar/onbeschikbaar, zie `docs/DECISIONS.md` D-041.)

Sinds D-044 blijft de rapportmap niet meer onbeperkt staan: bij een geslaagd
Outlook-concept verwijdert DocBot de map zodra geverifieerd is dat Outlook
alle bijlagen heeft overgenomen; bij de handmatige fallback vraagt DocBot
expliciet of de map opgeruimd mag worden (standaard "Nee", zodat er niets
verdwijnt vóór verzending); en een map die overblijft (bijvoorbeeld omdat de
gebruiker "Nee" koos, of door een crash tussen aanmaken en afronden) wordt
uiterlijk na zeven dagen automatisch verwijderd door dezelfde dagelijkse
opschoonronde als de standaardlog-retentie.

| Onderwerp | Vastgesteld | OPENSTAAND |
| --- | --- | --- |
| Supportontvanger | In de huidige opstartfase uitsluitend de enige ontwikkelaar, lokaal/configuratief bepaald | Er is momenteel geen waarneming of vervanger; bij afwezigheid wacht de rapportage op terugkeer van de ontwikkelaar. Bij functiewijziging of uitdiensttreding moet de configuratie opnieuw worden beoordeeld |
| Rapportmap op werkplek | Verwijderd na geverifieerde Outlook-bijlage, of na expliciete bevestiging bij de handmatige fallback; anders uiterlijk na zeven dagen automatisch opgeruimd (D-044) | Gevalideerd op een beheerde Windows-werkplek/compiled build |
| E-mail | Outlook-concept; verzending door gebruiker; speciale diagnostiekmap verwijdert berichten ouder dan zeven dagen automatisch | Mailtransport en eventuele langere retentie in herstelvoorzieningen, archieven en back-ups |
| Toegang | Gebruiker en, na verzending, uitsluitend de enige ontwikkelaar via het organisatorische Outlook-account | Geen afzonderlijke continuïteitsmaatregel in de opstartfase; toegang volgt het organisatieaccount en wordt bij functie- of uitdiensttreding door de organisatie ingetrokken |
| Incidentproces | Datalekken van DocBot vallen onder het algemene incident- en datalekproces van de organisatie en worden door de CISO afgehandeld | Verwijs naar de interne meldroute en procedure |

**Voorgesteld incidentproces:** een medewerker of de ontwikkelaar meldt een
vermoedelijk datalek met diagnostiek direct via de bestaande interne
incident-/datalekroute. De melder beperkt verdere verspreiding, bewaart alleen
de informatie die voor onderzoek nodig is en neemt niet zelfstandig een
besluit over externe melding. De CISO coördineert de eerste maatregelen,
classificatie en risicoanalyse, betrekt waar nodig de FG en andere
specialisten, registreert het incident in het organisatorische datalekregister
en beslist namens de organisatie of melding aan de Autoriteit Persoonsgegevens
en/of betrokkenen nodig is. Een meldplichtig datalek wordt volgens de
[richtlijn van de Autoriteit Persoonsgegevens](https://autoriteitpersoonsgegevens.nl/themas/beveiliging/datalekken/datalek-dit-moet-u-doen)
waar nodig binnen 72 uur na ontdekking gemeld. Leg in de interne instructie het
meldpunt en de bereikbaarheid van de CISO vast.

### 3.8 Optionele telemetrie

**Doel en noodzakelijkheid:** inzicht verkrijgen in het gebruik en de omvang
van DocBot, zodat systeembeheer de te verwachten belasting van de gebruikte
telefonie- en SMS-servers kan ramen en de benodigde beheer- en
servercapaciteit kan plannen. De telemetrie meet geen verzonden SMS-berichten;
een verwachting voor de SMS-server kan daarom alleen worden afgeleid uit de
omvang en activiteit van de DocBot-installaties.

Telemetrie is vanaf het ontwerp opgezet volgens dataminimalisatie: de
payload gebruikt een pseudoniem, willekeurig installatie-ID in plaats van
rechtstreeks tot een persoon herleidbare gegevens, en verzamelt bewust geen
telefoonnummers, hotstringinhoud, pakketinhoud of klembordinhoud (zie de
payloadlijst hieronder). Het installatie-ID is dus geen toekomstig te bouwen
alternatief maar staat er al vanaf het begin in.

Tijdens de huidige opstartfase wordt de Windows-gebruikersnaam daarnaast, als
bewust tijdelijke aanvulling op het installatie-ID, gebruikt om technische
signalen aan een getroffen gebruiker te kunnen koppelen en die gebruiker
gericht ondersteuning te bieden. Voorbeelden zijn een installatie waarbij
telefonie niet is geactiveerd en het onderzoek naar een eerder steeds
wisselend telemetrie-ID doordat DocBot werd gestart voordat de OneDrive-map
was gesynchroniseerd. De gebruikersnaam is niet bedoeld voor beoordeling van
prestaties, aanwezigheid of individueel werkgedrag. De noodzaak om de
gebruikersnaam mee te sturen is fasegebonden en moet aan het einde van de
opstartfase opnieuw worden beoordeeld. Als gerichte ondersteuning dan niet
meer nodig is, kan de gebruikersnaam simpelweg uit de payload worden
verwijderd: het installatie-ID blijft dan als het al aanwezige, minder
identificerende kenmerk in de payload staan voor de overige, hieronder
beschreven telemetriedoeleinden. Er hoeft dus geen nieuw
pseudonimiseringsmechanisme te worden ontworpen.

Telemetrie is lokaal configureerbaar en verzendt via POST naar een verplicht
met `https://` beginnende Power Automate/Teams-webhook. De eerste heartbeat
volgt tien seconden na de start en daarna standaard iedere vijftien minuten.

De payload bevat:

- willekeurig lokaal installatie-ID;
- Windows-gebruikersnaam;
- applicatienaam en -versie;
- starttijd en laatst-gezien-tijd;
- telefoon-gekoppeld- en hotstrings-ingeschakeld-status;
- cumulatief aantal gestarte belacties;
- cumulatief aantal lange of meerregelige hotstringacties;
- cumulatief aantal geslaagde sms-acties (het telefoonnummerveld op de
  sms-pagina is gevuld; niet elke keer dat sms wordt aangeboden of gekozen,
  en niet of de sms daadwerkelijk is verzonden).

De payload bevat volgens code en README geen computernaam, gebelde nummers,
hotstringafkortingen, vervangteksten, pakketinhoud of klembordinhoud.

**Ontvangers en toegang:** de lokaal geconfigureerde Power
Automate/Teams-omgeving. De leden van het RPA ontwikkel- en beheerteam hebben
toegang tot de uiteindelijke bestemming.

**Bewaring:** installatie-ID en cumulatieve tellers staan lokaal in
`settings.ini` en volgen de levenscyclus van het organisatorische
gebruikersprofiel. In de centrale telemetriebestemming worden logregistraties
ouder dan één jaar verwijderd.

**Informatie aan medewerkers:** de herkenbare telemetriesectie in `README.md`
beschrijft het doel, interval, de payload, uitgesloten inhoud, ontvangers en
bewaartermijn. Beoordeel daarnaast of opname in de organisatorische
privacyinformatie en het verwerkingsregister nodig is.

**OPENSTAAND:** definitieve AVG-grondslag voor medewerkergegevens, vastlegging
van het moment waarop de opstartfase eindigt en de Windows-gebruikersnaam
wordt herbeoordeeld, beoordeling van noodzakelijkheid en dataminimalisatie van
de overige velden, formeel kanaal-/flow-eigenaarschap, beheer en periodieke
controle van de leden van het RPA ontwikkel- en beheerteam,
Microsoft-contractketen, opslagregio en eventuele doorgifte buiten de EER,
aantoonbare toepassing van de jaarverwijderregel op exports en back-ups, en de
organisatorische procedure voor bezwaar- en inzagerechten.

## 4. Rollen en verantwoordelijkheden

Onderstaande tabel is een invulvoorstel. Rollen mogen pas als vastgesteld
worden beschouwd nadat de verantwoordelijke organisatie dit heeft bevestigd.

| Partij/rol | Voorlopige duiding | Status |
| --- | --- | --- |
| Gebruiksorganisatie/ziekenhuis | Waarschijnlijk verwerkingsverantwoordelijke voor patiënt- en medewerkersgegevens in de eigen werkprocessen | OPENSTAAND — formeel bevestigen |
| Medewerker | Geautoriseerde gebruiker onder verantwoordelijkheid van de organisatie | OPENSTAAND — gebruikersgroepen en mandaat vastleggen |
| Projecteigenaar/ontwikkelaar DocBot | Softwaremaker; alleen verwerker voor zover daadwerkelijk namens de organisatie persoonsgegevens worden verwerkt of ontvangen | OPENSTAAND — feitelijke support- en contractrol vaststellen |
| Beheerder telefonieserver | Interne beheerfunctie, verwerker of andere rol afhankelijk van organisatie en contract | OPENSTAAND |
| Aanbieder SMS-webapplicatie | Verwerker, subverwerker of zelfstandig verantwoordelijke afhankelijk van dienst en contract | OPENSTAAND |
| Microsoft/Power Automate/Teams/Outlook/OneDrive | Leverancier/verwerker binnen de Microsoft-contractketen | OPENSTAAND — contract, tenant, regio en subprocessors vastleggen |
| RPA ontwikkel- en beheerteam | Geautoriseerde ontvanger van de centrale telemetrie voor capaciteitsplanning en beheer | Toegang vastgesteld; formeel eigenaarschap en periodieke ledencontrole nog vastleggen |
| Ontvanger probleemrapport | In de huidige opstartfase uitsluitend de enige ontwikkelaar via het organisatorische Outlook-account; geen waarneming of vervanger bij afwezigheid | Vastgesteld voor huidige fase; ontvangerconfiguratie opnieuw beoordelen bij functiewijziging of uitdiensttreding |
| Functionaris gegevensbescherming | Adviseur/toezichthouder bij DPIA en AVG-beoordeling | OPENSTAAND — betrokkenheid en advies registreren |
| CISO/informatiebeveiliging | Beoordeling beveiligingsrisico's en maatregelen; afhandeling van datalekken van applicaties binnen de organisatie | Vastgesteld voor incidentafhandeling; interne meldroute en procedureverwijzing nog opnemen |
| Klinisch/functioneel eigenaar | Eigenaarschap zorgproces en medische pakketinhoud | OPENSTAAND — eigenaar aanwijzen |

## 5. Doeleinden en grondslagen

De repository kan technische doeleinden beschrijven, maar kan niet bepalen
welke grondslag de gebruiksorganisatie rechtsgeldig toepast. Per doel moet
zowel een grondslag uit artikel 6 AVG als, bij gezondheidsgegevens, een
toepasselijke uitzondering uit artikel 9 AVG worden vastgelegd.

| Verwerkingsdoel | Mogelijk relevante beoordeling | Vast te stellen door |
| --- | --- | --- |
| Patiëntcommunicatie via bellen/SMS | Noodzaak voor zorgverlening of bedrijfsvoering; bij gezondheidsinformatie ook artikel 9 beoordelen | Privacyjurist/FG en proceseigenaar |
| Zorgdocumentatie via hotstrings | Noodzaak en proportionaliteit binnen dossier-/zorgproces; artikel 9 beoordelen | Privacyjurist/FG en klinisch eigenaar |
| Medewerkerinstellingen en snelkiezen | Noodzaak voor uitvoering werkproces | Privacyjurist/FG en werkgever |
| Standaarddiagnostiek | Noodzaak voor beveiliging, continuïteit en support; minimale gegevens aantonen | Privacyjurist/FG, CISO en supporteigenaar |
| Uitgebreide logging/probleemrapport | Noodzaak, subsidiariteit en waarborgen; vinkje niet automatisch als AVG-toestemming behandelen | Privacyjurist/FG en supporteigenaar |
| Telemetrie | Capaciteitsplanning en tijdens de opstartfase gerichte technische ondersteuning; noodzakelijkheid, proportionaliteit en werknemerspositie beoordelen | Privacyjurist/FG, werkgever en producteigenaar |

**OPENSTAAND:** vul per doel de definitieve artikelen, nationale wettelijke
basis, noodzakelijkheid, gegevensminimalisatie en informatieplicht in. Neem de
uitkomst ook op in het verwerkingsregister van de organisatie.

## 6. Ontvangers en doorgiften

Voor iedere ontvanger moeten minimaal worden vastgelegd:

- naam en juridische entiteit;
- rol onder de AVG;
- doel en ontvangen gegevenscategorieën;
- contract of verwerkersovereenkomst;
- toegangsrollen en periodieke controle;
- opslagregio en eventuele doorgifte buiten de EER;
- toepasselijk doorgiftemechanisme en aanvullende waarborgen;
- bewaartermijn en verwijderprocedure;
- incident- en subverwerkersafspraken.

**OPENSTAAND ontvangersregister:** telefonieserverbeheer, SMS-aanbieder,
Microsoft-tenant en -diensten, supportmailbox/ticketsysteem, OneDrive-beheer en
eventuele back-up- of securitydienstverleners.

## 7. Bewaartermijnen

| Gegevens/verwerking | Technisch gedrag | Organisatorische termijn |
| --- | --- | --- |
| Niet-herkende klembordinhoud | Alleen lokaal onderzocht; niet bewust persistent opgeslagen | OPENSTAAND — bevestig dat geen andere werkpleklogging bestaat |
| Herkend klembordnummer | Tijdelijk in geheugen/status | OPENSTAAND — maximale procesduur vastleggen |
| Telefonieservergegevens | Buiten repository | OPENSTAAND |
| Persistente sessiecookie (telefonie) | In het Windows-register (`HKCU\Software\DocBot`, per releasekanaal), tot een nieuwe sessiecookie deze overschrijft; geen automatische verwijdering elders dan door een nieuwe waarde | OPENSTAAND — bevestig of/wanneer verwijdering bij profielbeheer nodig is |
| SMS-webappgegevens | Buiten repository | OPENSTAAND |
| Persoonlijke hotstrings | Tot wijziging/verwijdering/profielbeheer; `.bak` kan vorige versie bevatten | OPENSTAAND |
| Snelkiesnummers en instellingen | Tot wijziging/verwijdering/profielbeheer | OPENSTAAND |
| SMS-standaardtekst per pagina | Tot wijziging/verwijdering/profielbeheer; geen automatische reconciliatie/verwijdering bij een gewijzigde paginaconfiguratie | OPENSTAAND |
| Standaardlog | Actief plus één geroteerd bestand; rotatie bij circa 2 MB; regels ouder dan zeven dagen worden automatisch verwijderd (D-044) | Maximale termijn zeven dagen — geïmplementeerd en op een beheerde Windows-werkplek gevalideerd |
| Uitgebreid log | Tijdelijk gedurende rapportsessie; volgens sessielogica verwijderd, met sinds D-044 een vangnet van uiterlijk zeven dagen voor een bestand dat door een crash/geforceerd afsluiten wordt achtergelaten | Geïmplementeerd en op een beheerde Windows-werkplek gevalideerd |
| Probleemrapportmap | Verwijderd na geverifieerde Outlook-bijlage of expliciete bevestiging bij de handmatige fallback; anders uiterlijk na zeven dagen automatisch opgeruimd (D-044) | Geïmplementeerd en op een beheerde Windows-werkplek/compiled build gevalideerd |
| Supportmail/ticket | Speciale Outlook-map verwijdert diagnostische berichten ouder dan zeven dagen automatisch | Eventuele aanvullende retentie in herstelvoorzieningen, archieven en back-ups bevestigen |
| Telemetrie lokaal | Installatie-ID en tellers in `settings.ini` | OPENSTAAND |
| Telemetrie extern | Power Automate/Teams-omgeving; registraties ouder dan één jaar worden verwijderd | Maximale termijn één jaar; toepassing op exports en back-ups bevestigen |
| OneDrive/back-ups | Buiten repository | OPENSTAAND |

Termijnen moeten controleerbaar zijn en ook back-ups, mailboxen, exports en
uitdiensttreding omvatten. Alleen `zolang als nodig` is geen uitvoerbare
verwijderregel.

## 8. Autorisaties

### 8.1 Zichtbare technische maatregelen

- DocBot draait onder het Windows-account van de gebruiker.
- Het ontwikkelaarsdebugvenster is in de huidige code aan een specifiek
  Windows-account gekoppeld.
- Uitgebreide logging start alleen na een expliciet aangevinkt vak.
- De gebruiker kiest en verzendt het probleemrapport zelf.
- SMS-verzending blijft bij de gebruiker.
- Lokale configuratie met endpoints en secrets staat buiten Git.

### 8.2 Openstaande autorisatiematrix

Leg voor iedere rol lezen, wijzigen, uitvoeren, exporteren, verwijderen en
beheren vast voor:

- persoonlijke hotstrings, snelkiesnummers en instellingen;
- medische pakketinhoud en pakketvrijgave;
- standaard- en uitgebreide logs;
- probleemrapportmappen/-bestanden, supportmailbox en tickets;
- telemetriewebhook, Power Automate-flow en Teams-kanaal;
- telefonie- en SMS-serverlogs;
- lokale configuratie en build-/distributieomgeving;
- OneDrive, back-ups en gebruikersprofielen.

**OPENSTAAND:** eigenaar per autorisatiegroep, aanvraag-/goedkeuringsproces,
periodieke review, logging van beheertoegang en intrekking bij rolwijziging of
uitdiensttreding.

## 9. Transport- en opslagbeveiliging

| Stroom | Huidige technische maatregel | Openstaand risico/actie |
| --- | --- | --- |
| Telefonie | Interne netwerkdienst; POST; `ValidateLocalConfiguration()` blokkeert een niet-HTTPS `BaseUrl` bij opstarten (D-043) | Productie-TLS/certificaat/netwerksegmentatie en serverauthenticatie op de beheerde werkplek bevestigen |
| SMS | `ValidateSmsCallActionItem()` blokkeert een niet-HTTPS `SmsCallAction.Url` bij opstarten (D-043); Edge/browsercontext | Leverancier- en browserbeveiliging (verwerkersovereenkomst, TLS bij de SMS-webapplicatie zelf) vastleggen |
| Telemetrie | Code vereist een `https://`-webhook | Tenant, TLS-inspectie, ontvangers en retentie vastleggen |
| Probleemrapport per e-mail | Classic Outlook-concept of handmatige fallback | Mailtransport, classificatie, encryptie en externe ontvangers vastleggen |
| Documents/OneDrive | Windows-profiel en beheerde opslag | ACL's, tenant, synchronisatie, back-up en versleuteling bevestigen |
| LocalAppData/%TEMP% | Windows-profiel; automatische verwijdering van de tijdelijke rapportmap na verzending/bevestiging of uiterlijk na zeven dagen, bevestigd op een beheerde Windows-werkplek (D-044) | Schijfversleuteling, endpointbeheer |

Aanvullend moeten secure development, kwetsbaarhedenbeheer, incidentrespons,
sleutel-/secretbeheer en logging van beheerhandelingen worden gekoppeld aan
het NEN 7510-beheersysteem van de organisatie.

## 10. DPIA-screening

### 10.1 Juridisch criterium

Artikel 35 AVG verlangt een DPIA vóór verwerking wanneer aard, omvang,
context en doelen waarschijnlijk een hoog risico opleveren. Grootschalige
verwerking van bijzondere persoonsgegevens is een expliciet genoemd geval. De
functionaris gegevensbescherming moet bij de beoordeling worden geraadpleegd.

Officiële bronnen:

- [AVG, artikel 35](https://eur-lex.europa.eu/legal-content/NL/TXT/?uri=CELEX%3A32016R0679);
- [EDPB — Data Protection Impact Assessment](https://www.edpb.europa.eu/topics/accountability-and-compliance-tools/data-protection-impact-assessment_en);
- [Autoriteit Persoonsgegevens — grootschalige gegevensverwerking in de zorg](https://www.autoriteitpersoonsgegevens.nl/actueel/ap-geeft-uitleg-over-grootschalige-gegevensverwerking-in-de-zorg).

### 10.2 Voorlopige criteria voor DocBot

| Criterium | Voorlopige beoordeling | Onderbouwing/open punt |
| --- | --- | --- |
| Bijzondere/zeer persoonlijke gegevens | Ja in huidige ziekenhuisinzet | Telefoonnummers en probleemrapporten/uitgebreide logs kunnen patiëntgebonden informatie bevatten; generieke klinische hotstringtekst is op zichzelf geen gezondheidsgegeven |
| Kwetsbare betrokkenen | Ja mogelijk | Patiënten; concrete patiëntgroepen OPENSTAAND |
| Grootschaligheid | Waarschijnlijk via ziekenhuiscontext | Aantal gebruikers, patiënten, locaties en frequentie OPENSTAAND |
| Systematische monitoring | Mogelijk | DocBot bewaakt klembordwijzigingen; bepaal of dit organisatorisch als monitoring van medewerkers/betrokkenen geldt |
| Geautomatiseerde actie | Ja, technisch | Direct bellen en automatische hotstringvervanging; geen medische besluitvorming |
| Koppelen/combineren gegevenssets | Beperkt zichtbaar | Geen eigen patiëntdatabase; externe systemen en logs OPENSTAAND |
| Nieuwe technologie/oplossing | Niet zonder meer | AutoHotkey/UIA is technisch ondersteunend; organisatorische beoordeling OPENSTAAND |
| Belemmering rechten/dienst | Niet aangetroffen als doel | Misrouting of foutieve vastlegging kan wel gevolgen hebben |

### 10.3 Voorlopige conclusie

Er moet minimaal een gedocumenteerde DPIA-screening plaatsvinden. Gezien de
ziekenhuiscontext, mogelijke gezondheidsinformatie, kwetsbare betrokkenen,
grootschalige zorgverwerking en systematische klembordbewaking is het
voorzichtige uitgangspunt dat een DPIA nodig kan zijn.

De verwerkingsverantwoordelijke en FG moeten één van deze uitkomsten
vastleggen:

1. DocBot valt volledig binnen een bestaande, actuele DPIA; vermeld titel,
   eigenaar, versie, datum en de expliciet gedekte DocBot-gegevensstromen.
2. Een bestaande DPIA vereist een DocBot-aanvulling; leg scope en deadline
   vast.
3. DocBot vereist een afzonderlijke DPIA; wijs eigenaar, methode en deadline
   toe.
4. Een DPIA is niet nodig; documenteer de criteria, motivering en het advies
   van de FG.

| Besluitveld | Invulling |
| --- | --- |
| Verwerkingsverantwoordelijke | OPENSTAAND |
| FG geraadpleegd | OPENSTAAND |
| Bestaande DPIA onderzocht | OPENSTAAND |
| Titel/versie bestaande DPIA | OPENSTAAND |
| Definitieve uitkomst | OPENSTAAND |
| Motivering | OPENSTAAND |
| Restrisico en maatregelen | OPENSTAAND |
| Besluitdatum | OPENSTAAND |
| Eigenaar en herbeoordelingsdatum | OPENSTAAND |

Als een DPIA ondanks maatregelen een hoog restrisico laat bestaan, moet de
organisatie beoordelen of voorafgaande raadpleging van de Autoriteit
Persoonsgegevens nodig is.

## 11. Actielijst en gereedcriteria

| Actie | Eigenaar | Deadline | Status |
| --- | --- | --- | --- |
| Verwerkingsverantwoordelijke en overige AVG-rollen bevestigen | OPENSTAAND | OPENSTAAND | Open |
| Doel en grondslag per verwerking vaststellen | OPENSTAAND | OPENSTAAND | Open |
| Ontvangers- en verwerkersregister invullen | OPENSTAAND | OPENSTAAND | Open |
| Bewaar- en verwijdertermijnen goedkeuren | OPENSTAAND | OPENSTAAND | Open |
| Autorisatiematrix opstellen en controleren | OPENSTAAND | OPENSTAAND | Open |
| Productietransport telefonie en SMS beoordelen (applicatie dwingt HTTPS al af sinds D-043; productie-TLS/certificaat/authenticatie nog bevestigen) | OPENSTAAND | OPENSTAAND | Open |
| SMS-, Microsoft-, mail- en OneDrive-contractketen vastleggen | OPENSTAAND | OPENSTAAND | Open |
| DPIA-dekking of afzonderlijke DPIA met FG vaststellen | OPENSTAAND | OPENSTAAND | Open |
| Uitkomst koppelen aan verwerkingsregister en NEN 7510-risicoanalyse | OPENSTAAND | OPENSTAAND | Open |
| Medewerkers-/betrokkeneninformatie controleren | OPENSTAAND | OPENSTAAND | Open |

Deze vervolgactie is gereed wanneer alle `OPENSTAAND`-velden die voor de
productie-inzet relevant zijn ingevuld zijn of naar een formeel beheerd
organisatiedocument verwijzen, de FG de DPIA-screening heeft beoordeeld en
ieder restrisico een geaccepteerde maatregel, eigenaar en termijn heeft.

## 12. Wijzigingsbeheer

Herbeoordeel dit document bij wijzigingen aan:

- de intended purpose;
- gegevenscategorieën of betrokkenen;
- telemetrie- of loggingpayloads;
- ontvangers, leveranciers, endpoints of opslaglocaties;
- bewaartermijnen, autorisaties of transportbeveiliging;
- autonome acties of klinische pakketinhoud;
- de ziekenhuisbrede DPIA, het verwerkingsregister of relevante wetgeving.

Leg bij iedere herbeoordeling datum, versie, wijziging, beoordelaars, uitkomst
en eventuele nieuwe maatregelen vast.
