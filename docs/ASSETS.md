# Materijali za privatnu verziju

## Fotografije i likovi

Ulazne fotografije su pročitane sa korisnikovog računara i nisu uključene u APK niti kopirane u projekat:

- `/Users/matori/WhatsApp Image 2026-11-20 at 01.20.50.jpeg`: referenca identiteta lica.
- `/Users/matori/WhatsApp Image 2026-11-20 at 01.20.49.jpeg`: referenca identiteta i superherojske odeće.

Sledeće slike su napravljene ugrađenim **image_gen** alatom, sa uključenim transparentnim pozadinama. Izlazi su sačuvani u projektu i koriste se direktno. Python nije korišćen za prepravljanje fotografija.

### `assets/characters/private/boy-football.png`

Prompt:

> Use case: identity-preserve. Asset type: transparent full-body character sprite for a private mobile game for this child's family. Use the supplied face photograph as the identity reference. Create this same young boy as a polished, adorable 3D cartoon football player with a recognizable face, same brown hair and eye color, same young age. He wears Manchester City's sky blue football shirt, white shorts, sky blue socks, dark teal boots. Friendly small smile, standing front facing with a slight three-quarter turn, arms relaxed slightly away from torso, both hands and feet visible. Proportions like a high-quality children's animated film, soft toy materials, subtly rounded forms. Crisp, readable silhouette at small mobile sizes. Full body centered with generous transparent padding. Single character only. No ball, no background, no ground plane, no words, no name, no watermark. Preserve the identity and age of the reference child. Actual transparent background.

### `assets/characters/private/boy-hero.png`

Prompt:

> Use case: identity-preserve. Asset type: single full body transparent sprite for a young child's private mobile game. Image 1 references the same child's identity and his Spider-Man costume. Image 2 is the game's existing football character and defines the exact polished 3D cartoon rendering style and boy's face. Create the SAME BOY with same recognizable face, hair, eye color, age and proportions as image 2, wearing the red and blue Spider-Man costume from image 1, WITHOUT a mask. Full body standing, friendly little smile, arms slightly out, one hand doing a playful web-shooting gesture, both feet visible. Soft animated movie toy aesthetic matching image 2. Centered with generous transparent padding, no environment, no ground plane, no additional characters, no web strands beyond silhouette, no text or watermark. Actual transparent background.

### `assets/characters/private/haaland.png`

Prompt:

> Use case: stylized-concept. Asset type: single transparent full-body character sprite in a private family football game for a preschool child. Create recognizable Erling Haaland as a friendly polished 3D cartoon animated film footballer. Tall athletic adult, pale blond hair tied back, broad face and jaw, gentle cheerful expression. Manchester City sky blue football shirt, white shorts, sky blue socks, dark boots. Soft rounded toy-like rendering, natural skin, high-quality subtle materials. Front-facing slight three-quarter view, arms relaxed a little out from torso, full body including both boots, centered with transparent padding all around. Match a family animation aesthetic suitable beside a young boy character. No ball, no props, no background or ground plane, no text, no watermark. Genuine alpha transparent background.

## Zvuk i font

- Efekti, osam muzičkih nota i ambijent su originalno sintetisani skriptom `tools/make_audio.py` koristeći standardnu Python biblioteku. Nema preuzetih komercijalnih pesama ili snimaka fudbalera.
- Trinaest srpskih klipova napravljeno je build-time alatom `edge-tts`: muški `sr-RS-NicholasNeural` za fudbalera i ženski `sr-RS-SophieNeural` za naratora i vedriju repliku dečaka. Verzija 0.2.0 koristi srpski ćirilični zapis izgovora imena i brenda, normalan tempo za fudbalera i naratora, i tempo +5% / pitch +4Hz za dečakovu repliku. Usporavanje od 12% iz verzije 0.1.0 je uklonjeno. Tekstovi i parametri nalaze se u istoj skripti. Za ponovno generisanje potrebna je internet veza na razvojnom računaru, a ne na telefonu.
- Nunito variable font dolazi iz zvaničnog repozitorijuma `google/fonts`, putanja `ofl/nunito/Nunito[wght].ttf`, uz priloženu SIL Open Font License. Interfejs koristi težinu 650.
- Stadion, čaša, voda, sastojci, dugmad, čestice i ikone crtaju se lokalno kroz Godot; nisu preuzeti iz drugih igara.

Privatni paket nije javni brend igre. U budućoj javnoj verziji zameniti sadržaj u `assets/characters/private/` zasebnim originalnim likovima i izmeniti njihov izbor kroz `Game.boy_texture()` i zajednički `GameScreen`.

## Dodatak u verziji 0.2.0: zagrljaj

Slika `assets/characters/private/haaland-aleksej-hug.png` napravljena je ugrađenim **image_gen** alatom, sa pravim alfa kanalom. Reference su postojeći `boy-football.png` i `haaland.png`. Početni ekran prikazuje krupniji kadar iste ilustracije direktno kroz Godot, bez menjanja originalnih fotografija.

Prompt:

> Use case: identity-preserve. Asset type: central welcoming character illustration for a private preschool Android game's home screen. Image 1 is Aleksej, the young boy. Image 2 is the game's cartoon Erling Haaland. Preserve BOTH recognizable faces, hair, young child's age, outfits and the exact polished friendly 3D animated movie style of these references. Show the same two people sharing a warm, happy side hug: Haaland kneels down beside Aleksej so their heads are close, his arm gently around the boy's shoulders. Aleksej is standing and beaming happily at the viewer, one arm around Haaland. Both are in Manchester City sky blue shirts, white shorts, sky blue socks and boots. Full bodies with feet included. Comfortable, natural anatomy and wholesome family sports celebration. Single composition of two characters hugging, centered, clearly readable faces, soft natural light, genuinely transparent background, no environment, no ground plane, no words, no speech bubble, no watermark, no other characters. Keep the boy looking exactly like the supplied game reference, not a generic child. Warm joyful expressions.

Novi originalni efekat `assets/audio/sfx/sip_loop.wav` je kontinualno zvučno ispijanje sa šumom i neperiodičnim vodenim mehurićima. Zamenjuje ponavljanje kratkog tona pet puta u sekundi. Zvuk se pokreće i zaustavlja zajedno sa senzorom, praznom čašom, pauzom i promenom aktivnosti.

Glasovni klipovi u verziji 0.2.0 imaju skraćenu početnu/završnu tišinu i ujednačenu glasnoću (-16 LUFS, true peak -1.5 dB) uz lokalni FFmpeg kroz `imageio-ffmpeg`. Obrada ne menja identitet glasa niti imitira stvarne osobe. Generator prati i verziju obrade u manifestu.

## Dodatak u verziji 0.2.1: ikonica i dečje replike

Nova ikonica je `assets/launcher-hug.png`, napravljena ugrađenim **image_gen** alatom iz reference `assets/characters/private/haaland-aleksej-hug.png`. To je projektna ikonica, standardna Android ikonica i prednji sloj adaptivne ikonice. `assets/icon-background.svg` daje jednobojnu plavu podlogu adaptivne ikonice.

Prompt:

> Use case: identity-preserve. Asset type: square Android launcher icon, 1024 by 1024. Transform the supplied game's warm hug illustration into a polished square app icon. Preserve exactly the recognizable faces, hairstyles, ages and sky blue Manchester City shirts of Erling Haaland and young Aleksej from the reference. Composition: close-up heads and shoulders in a happy side hug, their heads touching, the adult's arm gently around the boy. Both smiling warmly at the viewer. Maintain the reference's friendly high-quality 3D animated family-film style. Plain solid light sky blue background #bfe7f2 all the way to the edges. BOTH FACES AND THE HUG must be centered inside the middle 65 percent of the square, with generous clear blue padding on all four sides, especially above their heads. This safety padding is essential because Android will crop the square to a circle or rounded squircle. No glass, no drink, no ball, no words, no lettering, no border, no watermark, no rounded outer canvas corners. One single square icon image.

Ukupno ima 15 lokalnih glasovnih klipova. Sve što govori dečakov lik ima ulogu `child`: `happy` („Jeee! Ja sam srećan.“), `offer_drink` („Halande, hoćeš pić?“) i `request_ball` („Halande, dodaj loptu.“). U ovoj verziji sva tri koriste isti sintetisani dečji stil, Sophie glas sa tempom +8% i visinom +30Hz. Fudbaler i dalje koristi zaseban muški Nicholas glas sa normalnim tempom. Nema snimanja ili kloniranja stvarnih glasova.

Ime je uklonjeno iz vidljivih tekstova ekrana. Zadržano je u privatnom profilu i govoru za lokalnu verziju. Govorni red pušta dečakovu ponudu pre Halandovog odgovora i ne dopušta da usputna pomoć preseče taj razgovor.


### Tematska Android ikonica

`assets/launcher-hug-monochrome.png` je transparentna jednobojna varijanta zagrljaja, napravljena ugrađenim **image_gen** alatom iz reference `assets/launcher-hug.png`. Izvoz je postavljen i za `launcher_icons/adaptive_monochrome_432x432`, pored standardne i adaptivne ikonice u boji.

Prompt:

> Use case: style-transfer. Asset type: Android themed launcher monochrome icon ALPHA MASK. Convert the reference hug icon to a bold, simple, flat single-color WHITE pictogram on a fully TRANSPARENT background. Show the silhouettes of the same TWO PEOPLE, an adult footballer with tied-back hair and a young boy, side by side in a warm side hug with the adult's arm around the child's shoulder. Two distinct rounded heads, short clean contours, simple friendly smiling facial features knocked out as transparent shapes, and a clearly visible curved embracing arm. Use ONLY opaque white foreground shapes and genuinely transparent negative space; no grey, no other colors, no shading, no gradients, no background square or circle. The overall hugging-pair silhouette should occupy only the central 62 percent of a square canvas, with large completely transparent margins on all four sides so Android circular masking keeps both heads intact. Clean vector-like flat stencil that remains readable at 48 pixels. No text, no lettering, no football team badges, no border, no watermark. Genuine transparency, not a checkerboard image.


## Dodatak u verziji 0.3.0: reakcije na ishod

Ukupno ima 17 lokalnih govornih klipova. Dodati su `lose_meme` i `lose_corner`, oba sa ulogom `child`. „Six, seven, Kidara“ koristi srpski fonetski zapis „Сикс, севен, кидара!“ kako engleski početak ne bi bio pročitan kao srpski pravopis. „Иди у ћошак!“ koristi isti dečji stil uz bržu/oštriju isporuku: tempo +18%, visina +34Hz, sa istom normalizacijom glasnoće. To je sintetisana interpretacija ljutitog izgovora, ne snimak dečaka.

`goal` sada izgovara tačno „Браво, Алексеј!“ muškim glasom fudbalera. Promene teksta i parametara su u `tools/make_audio.py` i manifestu klipova. Reakcije na završeni pokušaj imaju prednost nad ranijim razgovorom o dodavanju; obična uputstva ne prekidaju reakciju.

Nema novih generisanih slika u ovoj verziji. Fudbalski teren, veći gol, mali golman i oznake za dodir crtaju se direktno kroz Godot uz postojeće personalizovane likove.


## Dodatak u verziji 0.5.0: Čarobna voda

Nema novih slika. Voda, boje, oblici, talasi i ikonica spirale crtaju se kodom i shaderima kroz Godot. Tri nova originalna efekta sintetisana su standardnom Python bibliotekom u `tools/make_audio.py` (funkcija `fluid()`, sopstveni seed, ne menja postojeće zvuke):

- `assets/audio/sfx/fluid_drop.wav`: kap vode (mehurić čiji ton raste), mali pljusak i kratak „podvodni“ odjek. Igra ga menja po pentatonskim tonovima.
- `assets/audio/sfx/fluid_spread.wav`: meko širenje boje, filtrirani šum, tihi zvončići i nekoliko mehurića.
- `assets/audio/sfx/fluid_swish.wav`: kratak šum vode tokom poteza prstom.


## Dodatak u verziji 0.6.0: Put do Halanda

Nema novih generisanih slika. Teren, ograde, jezerca, pčelice, vetrenjače, autići, gol, kuca i kućica crtaju se kodom kroz Godot. Aleksej, Haland i slika zagrljaja su postojeći likovi iz `assets/characters/private/`. Princip igre (crtanje puta do kuće) pripada žanru; nivoi i grafika su originalni.

Sedam novih srpskih klipova napravljeno je istim `edge-tts` postupkom i normalizacijom kao ranije, bez imena deteta u tekstu:

- narator: `path_intro` („Нацртај пут до Халанда!“), `path_retry` („Пробај поново!“);
- dečak (uloga `child`), posle pređenog nivoa, redom: `path_win_level` („Јеее, прешао сам ниво!“), `path_win_yupi` („Јупииии!“), `path_win_to` („Тооо!“), `path_win_bravo` („Браво, Халанде!“), `path_win_abela` („А бела кос!“).

Nivoi su u `assets/levels/path.json` (uključen u Android izvoz), a pravi ih `tools/path_levels.py`.
