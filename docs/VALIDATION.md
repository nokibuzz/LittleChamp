# Provera verzije 0.6.0 za Alekseja

Verzija: **0.6.0**. Godot **4.7.2 stable**, Compatibility renderer. APK je privatna test verzija sa debug potpisom.

## Automatizovano

Integraciona scena ima 588 provera nad stvarnim ekranima. Prošla je i u headless režimu i u macOS prozoru sa stvarnim OpenGL rendererom, bez padova testova.

Obuhvaćeno:

- Nova ikonica sa zagrljajem u standardnoj, adaptivnoj i tematskoj Android izvoznoj konfiguraciji; vidljivi tekstovi ekrana ne referenciraju Aleksejevo ime.
- Početni ekran, navigacija i oba kostima kroz simulirani unos mišem i touch događaje.
- Punjenje do vrha, ograničenje na 24 dodatka i fizičko zadržavanje sastojaka u čaši.
- Jedan dodatak po dodiru, prevlačenje u čašu i odustajanje pri prevlačenju van čaše.
- Prihvatanje proizvoljnog napitka, sledeća narudžbina i odbijanje prazne čaše uz pomoć.
- Velika čaša, šest bočnih dodataka, voda / Coca-Cola / čokoladno mleko i izgovor upozorenja pri dodiru Coca-Cole.
- Ispijanje sirovim simuliranim senzorom u stranu i prema ustima, iz uspravnog i ravnog početnog položaja, bez dugmeta.
- Početna kalibracija bez slučajnog pražnjenja, kontinuirani zvuk ispijanja, zaustavljanje pri vraćanju telefona i nedostupnom senzoru, i čišćenje dodataka kada je čaša prazna.
- Očuvanje površine/volumena tečnosti pri više nivoa i uglova nagiba; tečnost je geometrijski ograničena čašom.
- Učitavanje privatnog profila i 17 lokalnih glasovnih klipova; upozorenje za Coca-Colu ne prekidaju manje važna uputstva.
- Deset minuta **simuliranog vremena** uz ponavljano dodavanje sastojaka i sipanje: tečnost i broj objekata ostaju ograničeni. Ovo nije merenje performansi fizičkog telefona.
- Piano Tiles: lista pet pravih pesama; svaka pesma ima kompletnu melodiju na postojećim klavirskim uzorcima, bez dve uzastopne pločice u istoj traci. Svih 210 pločica svih pesama odsvirano do kraja, sa tri zvezdice i zapamćenim rekordom. Prva pločica (KRENI) i naredne u režimu Lagano čekaju neograničeno; u režimu Brzo propuštena pločica završava pokušaj.
- Pločica čeka dodir bez vremenskog gubitka. Pogrešna traka završava pokušaj uz jednu od dve dečje replike; višestruki dodiri ne ponavljaju reakciju. Dugme za ponavljanje resetuje pokušaj. 
- Dečakova ponuda pića, reprodukcija Halandovog odgovora posle stvarnog završetka klipa, zaštita replike od prekidanja pomoćnim uputstvima i čišćenje reda govora pri isključivanju i promeni ekrana.
- Dečakova replika „Halande, dodaj loptu“ u fudbalskoj sceni.
- Nema dugmeta za šut ili dodavanje: pravi touch događaji na Halandu pokreću pas, a na golu šut. Dodir prazne trave ne šutira.
- Oba limita povratnih pasova (2 i 3), tačno jedan povratak po dodavanju i Halandov automatski šut na sledećem dodavanju.
- Odvojeno provereni dečakov i Halandov gol i promašaj uz determinističke RNG seedove; ponovljeni dodiri tokom animacije ne preskaču stanje.
- Povratna informacija po rezultatu, zaštita od duplog okidanja, ponavljanje dodirom terena i povratak u prethodnu aktivnost. Obe tražene dečje reakcije su dostižne.
- Pauziranje igre u postavkama, poništavanje zadržanih gestova, lokalno čuvanje postavki i zabrana zvuka dok je aplikacija suspendovana.
- Čarobna voda: kartica na početnom ekranu otvara aktivnost pravim dodirom; dve GPU ping-pong teksture; dodir pravi kap, oblike, talas i širenje boje; prevlačenje utiskuje trag, meša vodu i pušta oblike za prstom; dva prsta istovremeno dobijaju različite boje; uzastopni dodiri ne ponavljaju boju; dodir dugmeta u zaglavlju ne boji; dva minuta simuliranog neprekidnog crtanja ostaju ograničena (oblici, vrtlozi, talasi); bez dodira voda nastavlja tihim kapima; postavke pauziraju vodu i poništavaju zadržane prste. Zvuci kapi, širenja i poteza proveravaju se na stvarnom audio bazenu.
- Snimci `dist/preview-fluid*.png` iz stvarnog OpenGL renderera potvrđuju da se boja kreće i razliva kroz kadrove, bez okretanja slike između tekstura.
- Raspored na razmerama 360×640, 412×915, 800×1280 i 1080×2400, bez nejednakog skaliranja ili izlaska projektovanog ekrana iz vidljive oblasti.
- Ceo ekran (0.5.1): na izduženim ekranima kao 1080×2412 (Nothing Phone 2, 20:9) i na širim kao 800×1280, pozadina svakog ekrana pokriva celu površinu, bez belih traka. Zaglavlje se pomera do gornje ivice (ispod useka kamere), donja dugmad do donje ivice, Piano tabla, fudbalski teren, šank i Čarobna voda koriste dodatnu visinu. Android izvoz koristi `edge_to_edge` uz imerzivni režim.

## Android paket

- APK je uspešno izvezen i potpisan. Paket je preimenovan u `rs.littlechamp.family`, pa se instalira kao nova aplikacija, a ne kao ažuriranje verzija 0.1.0–0.4.0. `apksigner verify --verbose` potvrđuje v2 i v3 potpise.
- Paket: `rs.littlechamp.family`, verzija `0.6.0` / code `8`. Instalira se kao ažuriranje preko verzije 0.5.1.
- Minimum: Android API 24, odnosno Android 7.0. Target: API 36.
- Arhitekture: `arm64-v8a` i `armeabi-v7a`.
- `aapt dump permissions` ne prikazuje tražene Android dozvole. Nema INTERNET, CAMERA ili RECORD_AUDIO dozvole.
- Nema mrežnog koda u igri, reklamnih ili analitičkih integracija. Svi vizuelni i audio materijali upakovani su lokalno.

## Vizuelni pregled

U `dist/` su snimci ekrana iz stvarnog Godot renderera: početni zagrljaj, izbor superherojskog izgleda, Boba bar sa čokoladnim mlekom i Coca-Colom, naginjanje čaše, Piano Tiles, uspeh i gubitak melodije, novi fudbalski teren, gol, promašaj i postavke.

Likovi su pregledani nakon generisanja i nakon ubacivanja u scenu. Ilustracije imaju pravi alfa kanal i ne prikazuju pravougaonu pozadinu. Portret je korišćen kao referenca za City lik, a superherojska fotografija za drugi kostim.

## Preostala proba na telefonu

Korisnik je potvrdio da verzija 0.1.0 radi na njegovom Android telefonu. Verzija 0.5.0 je proverena automatizovano i u desktop rendereru; njen izmenjeni senzor i novi glasovi još zahtevaju probu na tom telefonu. Ne tvrdimo da su fizički senzor, ostvareni FPS i subjektivna prirodnost glasa potvrđeni ovom automatizacijom.

Prva ručna proba:

1. Instalirati novi APK (nova aplikacija; staru „Boba stadion“ instalaciju po želji obrisati), pa pokrenuti u avionskom režimu.
2. Napraviti sva tri napitka; posle sipanja nagnuti telefon u stranu i prema ustima, pa ga vratiti. Ponoviti iz ravnog početnog položaja. Proveriti zaustavljanje zvuka i praznu čašu.
3. Poslušati „Coca Cola nije zdrava“ (više ne sme da se čuje „minus“), dečakove replike, obe reakcije na promašaj i „Bravo, Aleksej!“. Izgubiti i ponoviti Piano Tiles, odigrati dodavanja do Halandovog šuta i probati direktan šut dodirom gola.
4. Zaključati telefon i vratiti se u igru; proveriti zvuk.
5. Igrati najmanje deset minuta i proveriti odziv, zagrevanje i raspored oko useka ekrana.
6. Otvoriti Čarobnu vodu, crtati jednim i sa dva prsta, poslušati kap, širenje i šum poteza, pa proveriti glatkoću (FPS) i zagrevanje posle nekoliko minuta.
7. Pokazati detetu jednom, pa posmatrati da li samostalno ponavlja aktivnosti i gde traži pomoć.

iPhone izdanje i veća fudbalska utakmica nisu deo ove isporuke.

Podrazumevana verovatnoća gola je 75% za oba igrača. To je jednostavan nasumični casual model, bez takmičarskog rangiranja ili stvarnog modela fudbalske preciznosti. Fizički touch i audio-utisak nove verzije ostaju za probu na telefonu korisnika.

- Put do Halanda (0.6.0): svih 50 nivoa ima sačuvano rešenje koje pronalazi `tools/path_levels.py` (prostorno-vremenska pretraga), a integracioni test ga ponovo pušta kroz `PathSim` i proverava da svi stižu kući bez sudara. Test crta linije pravim dodirima, proverava da ograda zaustavlja liniju, da istovremeni susret na raskrsnici izaziva sudar i ponovni početak, i da pređen nivo otključava sledeći i čuva napredak.
