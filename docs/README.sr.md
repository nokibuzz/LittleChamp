# LittleChamp — beleške na srpskom

Privatna Android igrica za Alekseja, uzrasta 3–5 godina. Verzija **0.6.0**. Aleksej iz dostavljenih fotografija igra se uz Halanda: pravi napitke, svira Piano Tiles, dodaje loptu i šutira dodirom igrača ili gola, boji čarobnu vodu prstima i crta put do Halanda kroz 50 nivoa. Dostupni su City dres i superherojski izgled.

## Instalacija na Android

1. Prebaci `dist/LittleChamp.apk` na telefon, putem USB-a ili privatnog prenosa fajlova.
2. Otvori APK u aplikaciji za fajlove. Ako Android zatraži, dozvoli toj aplikaciji instaliranje iz tog izvora.
3. Izaberi **Instaliraj**, pa **Otvori**. Internet nije potreban ni za jednu aktivnost.

Od verzije 0.5.0 paket se zove `rs.littlechamp.family`, pa se instalira kao **nova aplikacija**. Stara instalacija „Boba stadion“ (`rs.bobastadion.family`) može se obrisati; njeni lokalni rekordi i podešavanja ne prelaze automatski.

Ovo je privatna test verzija potpisana lokalnim Godot debug ključem, a ne izdanje za Google Play. Podržani su Android 7.0+ i ARM/ARM64 uređaji. Sačuvaj ključ u `.tools/editor_data/keystores/debug.keystore` ako želiš da buduće verzije ažuriraju ovu instalaciju bez deinstalacije. Ključ nije deo izvornog paketa za deljenje.

## Kako se igra

- **Ikonica aplikacije:** zagrljaj Halanda i Alekseja, za standardnu, adaptivnu i jednobojnu tematsku Android ikonicu.
- **Početni ekran:** Aleksej i Haland se grle u City dresovima. Kartice vode u Boba bar, Piano Tiles, direktno na teren i u Čarobnu vodu. Aleksejev lik kaže „Jeee! Ja sam srećan.“; dodir ilustracije ponavlja rečenicu.
- **Boba bar:** velika, realistična staklena čaša (debeli zidovi i dno, 3D obod i površina, odsjaji, kondenzacija, gazirani mehurići i pena) na drvenom pultu. Gore su voda, Coca Cola i čokoladno mleko. Drži napitak da sipaš, a dodatke dodirni ili prevuci sa bočnih polica u čašu. Kružnim pokretima po čaši mešaj. Coca Cola prikazuje i izgovara „Coca Cola nije zdrava“.
- **Ispijanje:** posle sipanja nagni telefon oko 50–60 stepeni u stranu ili prema ustima. Tečnost se naginje i prazni uz zvuk ispijanja. Vrati telefon u početni položaj da zaustaviš pijenje. Nema dugmeta „Popij“. Položaj se kalibriše tokom punjenja, pa telefon može početi i uspravno i ravno. Posle prekida ili otvaranja postavki ponovno se kalibriše.
- **Posluživanje:** dugme „Posluži“ daje napitak gostu, a kružna strelica pravi novu čašu. Dugme „Gol“ vodi na teren. Kada nudi napitak Halandu, dečak prvo kaže „Halande, hoćeš pić?“, a zatim Haland odgovara. Replike se reprodukuju redom.
- **Piano Tiles:** izaberi pravu pesmu (Blistaj, zvezdo mala; Srećan rođendan; Bratec Martin; Oda radosti; Zvončići) i dodiruj pločice koje padaju niz četiri trake. Svaka pločica svira sledeću notu melodije na klaviru, sa basom. Režim **Lagano** čeka da dete dodirne pločicu; režim **Brzo** je pravi Piano Tiles: propuštena pločica završava pokušaj, a tempo raste. Pogrešna traka završava pokušaj u oba režima, uz jednu od dve dečje reakcije. Rezultat daje do tri zvezdice, a najbolji rezultat se pamti. Na računaru rade i D, F, J, K.
- **Na teren:** nema dugmeta za dodavanje ili šut. Dodirni **Halanda** da mu dodaš loptu ili **gol** da šutneš. Haland automatski vraća loptu dva ili tri puta (limit se bira za svaku rundu). Ako mu ponovo dodaš posle tog limita, on sam šutira. Tokom putovanja lopte ponovljeni dodiri se zanemaruju. Posle ishoda dodirni teren da probaš ponovo.
- **Gol ili promašaj:** oba igrača imaju 75% šanse za gol; promašaj se vidi kao odbrana ili lopta pored stative. Pogodak izgovara „Bravo, Aleksej!“. Promašaj ili gubitak u Piano Tiles nasumično izgovara dečjim glasom „Six, seven, Kidara“ ili „Idi u ćošak!“. Druga replika ima brži, oštriji izgovor. Ishod ima prednost nad ranijim razgovorom o dodavanju.
- **Čarobna voda:** tamna „vodena“ tapeta preko celog ekrana, bez kraja i bez bodova. Svaki novi dodir dobija novu jarku boju; prevlačenjem prst ostavlja trag boje koji voda dalje nosi, kovitla i razliva. Uz prst se pojavljuju oblici (zvezde, srca, cvetovi, ribice, kapi, dijamanti, mehurići) koji plutaju i nestaju, a dodir šalje talas preko površine. Radi više prstiju istovremeno, svaki svojom bojom. Boje polako blede, pa ekran nikad ne postane mutan; kada niko ne dodiruje, padaju tihe kapi pa voda ostaje živa. Zvuk: kap pri svakom dodiru (tonovi pentatonike, pa niz dodira zvuči kao melodija), meko „širenje“ kada se boja razlije posle dodira ili poteza, i šum vode tokom dužeg poteza.
- **Izgled:** City dres i superherojski kostim biraju se na početnom ekranu.
- **Zupčanik:** zasebno uključi ili isključi efekte i note, srpskog naratora i pozadinsku muziku. Postavke se pamte lokalno.

## Pokretanje na ovom Mac-u

Dvaput klikni `tools/run.command`, ili pokreni:

```sh
./tools/run.command
```

Godot editor: `.tools/Godot.app`. Projekat: `project.godot`. Lokalno je pripremljen Godot **4.7.2 stable**, Android SDK sa build tools 36.0.0 i Java 21. Mobilni izvoz koristi Compatibility renderer, bez dodatnih Godot plugina ili Gradle zavisnosti.

## Razvoj i provere

```sh
./tools/test.sh
./tools/build-android.sh
```

Alati mogu koristiti drugi Godot izvršni fajl kroz promenljivu `LITTLECHAMP_GODOT`. Za novu mašinu koristi `tools/bootstrap-macos.sh`; izvorni audio i slike su već uključeni i ne zahtevaju ponovno generisanje.

Integracioni testovi pokreću prave scene, proveravaju miš i touch unos, granice tečnosti, sastojke, sve melodije, fudbalske akcije, postavke, prekid zvuka i više razmera ekrana. Za snimke ekrana iz stvarnog renderera:

```sh
.tools/Godot.app/Contents/MacOS/Godot --path . tests/integration.tscn -- --capture
```

Snimci se čuvaju u `dist/preview-*.png`. Za ponašanje, ostvarene provere i preostale ručne testove vidi `docs/VALIDATION.md`.

## Struktura i nastavak

- `scripts/`: aktivnosti, zajedničko crtanje i dugmad, lokalne postavke, zvuk i navigacija.
- `assets/characters/private/`: tri transparentna personalizovana lika. Originalne fotografije nisu kopirane u aplikaciju.
- `assets/audio/`: upakovani originalni efekti, note, ambijent i neutralni srpski narator.
- `docs/ASSETS.md`: poreklo materijala i promptovi za generisane likove.

Nema mrežnih poziva, reklamnog SDK-a, analitike, naloga ni kupovina. Android manifest ne traži internet, kameru ili mikrofon. Igra ne šalje fotografije ili rezultate sa telefona.

iPhone izdanje, slobodna fudbalska utakmica sa kontrolisanjem igrača i javno objavljivanje nisu urađeni u ovoj fazi. Za javnu verziju zameniti privatni paket likova originalnim junacima; ostatak ponašanja igre je odvojen od tih ilustracija.

Nunito font je distribuiran uz svoju SIL Open Font License u `assets/fonts/OFL.txt`. Srpski glasovi su unapred sintetisani sa srpskim fonetskim zapisom imena: `sr-RS-NicholasNeural` za fudbalera, `sr-RS-SophieNeural` za naratora i vedriju repliku dečaka. To su izmišljeni glasovi likova, bez kloniranja stvarnih glasova. Uklonjeno je usporavanje iz prve verzije.

Ime i padeži su u `assets/characters/private/profile.json`. Za javnu verziju ukloniti privatni profil, zameniti privatne ilustracije i ponovo generisati neutralne glasovne klipove. Tekst, uloga, parametri i hash svakog klipa su u `assets/audio/voice/manifest.json`; generator ne koristi zastareli snimak kada se tekst ili glas promeni.

Za ponovno generisanje zvuka u razvojnom okruženju instalirati `edge-tts` i `imageio-ffmpeg`, pa pokrenuti `tools/make_audio.py`. Aplikacija koristi gotove datoteke i te zavisnosti nisu deo Android izvršavanja.

U verziji 0.2.1 Aleksejevo ime se koristi samo u govoru, ne na ekranima igre. Sve tri replike koje izgovara njegov lik (`happy`, `offer_drink`, `request_ball`) koriste isti vedriji sintetisani glas u dečjem stilu. To nije snimak ili klon stvarnog dečakovog glasa.

Verzija 0.3.0 dodaje dve dečje reakcije (`lose_meme`, `lose_corner`), ukupno 17 lokalnih govornih klipova. Sve prethodne ilustracije, ikonica zagrljaja, Boba bar i lokalne postavke ostaju deo iste aplikacije.

Verzija 0.4.0 osvežava ceo izgled (zajednički vizuelni sistem: gradijenti, meke senke, jača tipografija, animirani pritisak dugmeta, prekidači u postavkama), donosi novi Piano Tiles sa pet pravih pesama iz javnog domena i sintetisanim klavirom (`assets/audio/piano/`, E2–D6), realističnu čašu u Boba baru i ispravljen izgovor upozorenja: „Кока Кола“ bez crtice, jer je TTS crticu čitao kao „minus“. Klavir se ponovo generiše sa `tools/make_audio.py piano`.

Verzija 0.5.0 dodaje četvrtu aktivnost, **Čarobna voda** (`scripts/fluid.gd`). Boja se čuva na GPU-u u dve naizmenične SubViewport teksture (360×640): svaki kadar jedna tekstura pomera sliku druge kroz sporu „curl noise“ struju i vrtloge koje ostavlja prst, a novi potezi se utiskuju preko nje. Prikazni shader dodaje talase dodira i sjaj tečne površine. Tri nova originalna zvuka (`fluid_drop`, `fluid_spread`, `fluid_swish`) prave se sa `tools/make_audio.py fluid`. Početni ekran sada ima četiri niže kartice.
