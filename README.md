# Ponad koronami

Z kapsuły w ciemnym lesie biegniesz do jaskini. Pokonaj sześć fal, przejdź przez rozświetloną bramę i wzleć wzdłuż olbrzymiej łodygi do zamku nad chmurami. Przetrwaj siedem rogów na Złotym placu, a potem zmierz się z sześcioma bestiami w drodze przez ocean. Na dnie czekają jeszcze dwie. Gra zawiera intensywne błyski światła i sceny przemocy.

## Uruchomienie

1. Sklonuj projekt albo rozpakuj cały ZIP. Pobierz [Godot 4.7.2 Standard](https://godotengine.org/download/archive/) dla swojego systemu. Wersja .NET nie jest potrzebna.
2. W menedżerze projektów wybierz **Importuj**, wskaż `project.godot` i poczekaj na import modeli. W edytorze naciśnij **F5**.
3. **F** rozpoczyna grę, **Esc** lub **P** wstrzymuje. Gra działa offline. Nie potrzebujesz konta AI ani klucza API.

Masz `godot` w PATH? W katalogu z `project.godot` wykonaj:

```sh
godot --headless --path . --import
godot --path .
```

Na macOS zamiast `godot` możesz też użyć `/Applications/Godot.app/Contents/MacOS/Godot`. `godot --path . -- --local` włącza prostsze modele w galerii zamiast domyślnych Hero.

## Wybór poziomu i testy

W menu wybierz **Wybór poziomu** (**T**). Kliknij nazwę, wybierz ją strzałkami i zatwierdź **Enterem** albo naciśnij **1** (las), **2** (podziemny las), **3** (kraina nad chmurami), **4** (Oblężenie), **5** (Wielki Potop, od powierzchni oceanu), **6** (Złoty plac) lub **7** (Dno otchłani).

**T → 6** zaczyna walkę z Krwawym Jeleniem od razu z karabinem. Jeśli chcesz poeksperymentować z niszczeniem placu, włącz nieśmiertelność klawiszem **I**.

**T → 7** przenosi cię prosto do chwili, gdy otwiera się oko na dnie. Masz cały arsenał: **1** Gwóźdź Arki, **2** Siedem Trąb, **3** Pieczęć Ciszy, **4** Sąd Ostateczny.

- **I** przełącza nieśmiertelność w wyborze poziomu i podczas gry testowej. Ochrona przechodzi na kolejne poziomy i działa po powtórzeniu walki.
- **Oblężenie:** **U** ulepsza broń bez odłamka, a **B** wystrzeliwuje czarną dziurę. Przyciąga hordę, a zapadając się rani także pobliskiego bossa. Nie zajmuje slotu ani nie zużywa amunicji.
- **Wielki Potop i Dno otchłani:** **B** włącza superstrzał niezależnie od nieśmiertelności. Jedno trafienie dowolną bronią w słaby punkt zabija tylko trafioną bestię. Na dnie musisz trafić każdą z osobna. Ponowne **B** przywraca zwykłe obrażenia.

**Nowa gra** zawsze rozpoczyna zwykłą kampanię bez ułatwień testowych.

## Jak grać

**F** rozpoczyna grę, **F1** otwiera pomoc, **Tab** galerię. **Esc** lub **P** wstrzymuje rozgrywkę i uwalnia kursor. W pauzie **P** wznawia grę, **Esc** lub **M** wraca do menu i kończy podejście, **Enter** zatwierdza zaznaczony przycisk (domyślnie **Wznów**), **X** zamyka grę. Poruszaj się **WASD**, rozglądaj myszą, biegnij z **Shift**, skacz **Spacją**. **Q** to unik w kierunku ruchu.

1. **Las.** Wyjście z kapsuły możesz pominąć **Spacją**. Myśl bohatera pojawia się jako napis. Masz nóż pod **1**, atakujesz **LPM**. Gdy usłyszysz ryk, uciekaj z oznaczonego miejsca. Nóż nie przebije skóry olbrzyma. Szukaj gwoździarki na szlaku. Po 20 sekundach zza drzew wyjdą łowcy. Trafienie od razu sprowokuje grupę. Jeśli poczekasz, sami ruszą w pościg. **E** pozwala wpłynąć na polowanie na mamuta, walkę o ogień i obronę rannego. Nie musisz zabijać olbrzymów, by dostać się do jaskini ponad 2,4 km od kapsuły.
2. **Podziemny las.** Za skalnym łukiem czeka następne 2,4 km do przejścia. Zebrana broń zostaje z tobą. Kieruj się strzałką i szukaj ognia. Po porażce **Enter** wznawia grę od punktu kontrolnego. W pauzie **N** pomija bieżący szlak.
3. **Oblężenie.** Tutaj odkładasz nóż. Zebrane bronie zajmują kolejno miejsca **1–8**. **LPM** atakuje, **R** przeładowuje, **PPM** odpala zebraną Supernowę. Walcz z łowcami i ich bestiami. Zbieraj odłamki, również po drugiej i czwartej walce z bossem. **U** wydaje jeden na trzymaną broń. Do +7 zmieniają się jej wygląd i atak: szpony leczą mocniej, miecz rośnie o 60 cm, kotwa łapie drugiego wroga, pistolety rykoszetują, kauter razi szerzej, łańcuch się wydłuża, prąd przeskakuje na więcej celów, a gwoździe lecą coraz szerszym wachlarzem. **G** odbiera życie widocznym wrogom, nawet bez broni. Po osiągnięciu celu fali pokonaj jej bossa. Po trzecim zapamiętujemy twój ekwipunek i wynik do powtórki od czwartej fali. Wyjście do menu kasuje punkt kontrolny.
4. **Wyspy.** Po szóstej walce biegnij do światła. Po wyjściu z tunelu możesz latać. Wypatruj dwóch olbrzymów po bokach zamku i skrzydeł nad wyspami. Przytrzymaj **Spację**, wzleć powyżej 52 m i leć w stronę złotego znacznika. Puść klawisze, aby zawisnąć. **Shift** przyspiesza, **Ctrl** obniża lot. Wyląduj przed bramą zamku.
5. **Złoty plac.** Pod zamkiem naciśnij **Enter** albo kliknij **Na plac**. Plac ma 600 m średnicy, a razem z ulicami 920 m. Celuj w głowę i strzelaj **LPM**. Puszczaj spust między seriami, żeby schłodzić broń. Po porażce **Enter** przywraca cały plac.

   **Moce.** **F** przełącza lot, **Spacja / Ctrl** wznosi i obniża, **Shift** przyspiesza. **PPM** przebija bestię i burzy budynki. **E** rozbija ziemię i przerywa plagę. Im wyżej zaczynasz nurkowanie, tym większy zasięg uderzenia. Przytrzymaj **R**, żeby wykopać pod sobą dół do 100 m. Piechota wpada do środka, skrzydlate potwory lecą za tobą. Wyjdź lotem.

   **Hordy.** Po każdej bestii natychmiast pojawia się 1000 potworów. **1–3** wybiera w trakcie walki losową broń albo moc. Kolejna kopia wzmacnia broń. Od Jeźdźca nagrody dają dwa poziomy. **Tab** lub **rolka** zmienia broń. Wskazówki po prawej prowadzą do dwóch skrytek: rozbij dom na wschodzie i przekop się do krypty pod bazyliką. Zbliż się do świecącego znaku.

   **Sąd Ostateczny.** Każdy róg przywołuje większą bestię. Jej plaga powraca, dopóki jej nie zabijesz. Zejdź z drogi krwawemu gradowi Jelenia i głazom Pieca Popiołów. Omijaj truciznę Żmija i błyskawice Serafina. Przed rojem Królowej i konnicą Jeźdźca zrób unik **Q** w bok, nie w tył. Gdy Gardziel Ziemi rozłupie posadzkę, przeskocz wstrząs **Spacją**.
6. **Wielki Potop.** Po pokonaniu hordy Gardzieli Ziemi woda zalewa plac i walka na oceanie zaczyna się automatycznie. Celuj myszą w świecące oczy bestii i strzelaj harpunem (**LPM**). Amunicja się nie kończy, ale po strzale poczekaj na przeładowanie. Pancerz zatrzymuje harpun. Gdy usłyszysz ostrzeżenie, zejdź z drogi mackom (**WASD** i **Q**).
7. **Głębia.** Po każdym starciu płyń do błękitnego światła. **Ctrl** zanurza, **Spacja** wynurza, **Shift** przyspiesza. Traf w otwartą źrenicę Oka. Przed cięciem Płaszcza odpłyń w górę lub w dół. Przed Wstęgą i Dzwonem uciekaj w bok. Gdy uderza Korona, szukaj luki w fali. Uważaj na zmyłki: po uniku nasłuchuj kolejnego ostrzeżenia i obserwuj, czy bestia zmienia kierunek lub głębokość. Po pokonaniu Korony popłyń na dno.

   **Wyciek.** Po trafieniu pod wodą masz około 20 sekund na uszczelnienie skafandra. Przytrzymaj **R** przez 2 sekundy zamiast strzelać albo dopłyń do złotego zbiornika. W każdej podwodnej walce masz jeden. Przy wrakach też odzyskasz powietrze.

   **Sprzęt.** Zaczynasz z Gwoździem Arki. Pozostałe bronie znajdziesz przy złotych lampach na pierwszych trzech wrakach. **1–4** wybierają broń w kolejności zebrania. Możesz też ominąć wraki i pokonać wszystkie bestie samym Gwoździem. Przytrzymaj **LPM**, by strzelać po każdym przeładowaniu. Wyjątkiem jest lanca.

   - **Gwóźdź Arki** strzela precyzyjnie. Trafienie przywraca część powietrza, ale nie zatrzymuje wycieku.
   - **Siedem Trąb** wystrzeliwuje wachlarz grotów. Odrzut wyrywa cię z paszczy nawet wtedy, gdy chybisz.
   - **Pieczęć Ciszy** na krótko spowalnia trafioną bestię i jej ataki.
   - **Sąd Ostateczny** to lanca. Przytrzymaj **LPM** do pełnego naładowania i puść, by strzelić. Jeśli puścisz wcześniej, strzał nie padnie. Trafienie uszczelnia skafander i chroni przed następnym ciosem.

8. **Dno otchłani.** Traf w otwarte oko. Gdy dno zacznie się poruszać, walcz z kolosem. Po jego śmierci muzyka ucichnie. Przeszukaj mrok latarką, aż zobaczysz zęby. Dopiero gdy pokonasz drugiego drapieżnika, wygrasz.

   **Powrót.** Po porażce **Enter** powtarza starcie z pełnym zdrowiem, powietrzem i sprzętem z początku walki. Na dnie wracasz do oka, nawet jeśli zabiła cię druga bestia. Po zwycięstwie **Enter** rozpoczyna Wielki Potop od powierzchni, a **M** wraca do menu. Wyjście do menu kasuje punkt kontrolny i ekwipunek z oceanu.

### Jak porównać dwie wersje postaci

Z menu wejdź do galerii przez **Tab**. Wciśnij **1** i **Spację**, obróć portiera lekko bokiem. **H** przełącza zestaw dla całej obsady. Przyjrzyj się powiekom, włosom, szwom rękawa i temu, czy głowa siedzi na szyi. Następnie wybierz **2**, wznów ruch i obejrzyj krok z boku. Z dystansu **3** spróbuj rozpoznać postać tylko po sylwetce.

**← / →** zmieniają postać, **A/D** lub przeciągnięcie myszą obraca ją, **L** przełącza oświetlenie materiału, **C** przełącza cień. **Tab** zamyka podgląd. Modele porównasz w galerii niezależnie od walki w jaskini. Kamera i otoczenie są te same, ale obie metody mają różne szkielety i animacje. To porównanie całych postaci, nie samych tekstur.

## Od pomysłu do człowieka w korytarzu

1. **Ustal wzorzec.** Zanim zamówisz ruch, określ zawód, wiek, sposób chodzenia i jeden detal czytelny z końca korytarza. U portiera to przechylona głowa, pasiasty sweter i żółty identyfikator. W [art](art) są oryginalne obrazy i prompty. Kolejne postacie zestawiaj z pierwszym zaakceptowanym wzorcem, nie z ostatnią generacją.
2. **Sprawdź bryłę.** Zwykła płaska ilustracja nie wystarczy do obrotu. W lokalnym wariancie Python, NumPy, OpenCV i SciPy posłużyły do dopasowania przekrojów głowy, tułowia i kończyn, nałożenia zdjęć syntetycznych z kilku stron na atlas i zapisania siatki ze szkieletem do [GLB](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html). To szybki sposób na prototyp. Dłonie, włosy i łączenia materiałów w profilu zdradzają uproszczenia.
3. **Porównaj z rekonstrukcją.** W [Ludo Hero](https://ludo.ai/docs/3d-generator/image-to-3d-character) użyliśmy zaakceptowanego frontu, docelowo 70 tys. trójkątów i materiału PBR 2048. Sprawdź najpierw cztery strony postaci. Odrzuć zrośnięte ręce, podwójne akcesoria lub błędne proporcje, zanim zapłacisz za szkielet. Plecy wygenerowane z jednego ujęcia są interpretacją.
4. **Przywróć rysy.** Wyrenderuj przód bez perspektywy. Porównaj środki oczu, czubek nosa i usta z oryginałem. Dopasuj położenie tych czterech punktów, przenieś szczegóły na przednią część mapy koloru i wygaszaj je przed skroniami. Nie maluj nowej twarzy na profilu. Zostaw mapy wypukłości i szorstkości do oświetlenia przez silnik.
5. **Nadaj ciężar.** W Hero szkielet ma 22 kości. Presety `idle_injured`, `walk_limp`, `status_confused` wyeksportowaliśmy jako `idle`, `walk`, `stun`. W obu zestawach te same trzy nazwy obsługuje [figure.gd](figure.gd). Przeskaluj siatkę, szkielet i ruch razem. Portier mierzy 1,79 m. W każdej klatce sprawdź najniższy punkt buta po ugięciu kości. Przesuwaj postać w świecie tylko raz, w kodzie gry. Ogranicz niezamierzony dryf i nadmierny skłon głowy.
6. **Oceń w grze.** Najpierw porównaj materiał bez światła, potem światło górne, odbite i cień przy stopach. Obejrzyj chód, zatrzymanie i reakcję na błysk. Pojedynczy ładny portret nie zalicza tego testu. To modele do gry, bez animacji mimiki i symulacji tkaniny.

W repo są gotowe modele [lokalne](models) i [Hero](hero), nie konta, surowe zadania ani skrypty zakupowe. W tym eksperymencie budżet Hero na postać wyniósł 15 kredytów za bryłę, 1 za szkielet i 3 × 0,5 za ruch, łącznie 87,5 za pięć postaci. To nie jest gwarancja ceny. Przed zamówieniem sprawdź [API](https://api.ludo.ai/api-documentation#tag/3D-Models/operation/create3DModel), prawa do obrazów i [warunki Ludo, zwłaszcza §6.3 i §6.7](https://ludo.ai/terms-of-service). Nie przesyłaj poufnych materiałów. Silnik nie łączy się z usługą.

## Jak pracuję z Astrą w terminalu

Raz zapisuję stałe granice w [AGENTS.md](AGENTS.md). Po powtarzającym się problemie tworzę `skills/nazwa/SKILL.md`. W nagłówku daję nazwę i opis sytuacji, która ma uruchomić instrukcję. W treści zapisuję dane wejściowe, kroki, moment mojej decyzji i konkretny dowód, że działa. W projekcie są trzy przykłady zastosowania:

- [task-flow](skills/task-flow/SKILL.md): co gracz robi, co widzi i jak sprawdzić porażkę. Przykład: przejście musi być dostępne po pokonaniu szóstego bossa.
- [fairytale-look](skills/fairytale-look/SKILL.md): pilnowanie kierunku światła, palety i stylu względem jednego wzorca.
- [create-character](skills/create-character/SKILL.md): opis postaci, wybór wyglądu, budżet, ruch i odbiór w grze, w tej kolejności.

Jeżeli masz skonfigurowane `omp` i dostęp do modelu, uruchom w katalogu projektu:

```sh
omp models find gpt-6.3-astra
omp --model openai-codex/gpt-6.3-astra --approval-mode always-ask --skill skills/task-flow --skill skills/create-character --skill skills/fairytale-look
```

Jeżeli wyszukiwanie nie pokazuje tego modelu, użyj dostępnego identyfikatora. Instrukcje możesz też przeczytać i wkleić do innego narzędzia. Przykładowe pierwsze zadanie:

> Przeczytaj AGENTS.md i task-flow. Spraw, żeby gracz mógł wznieść się szybciej bez zmiany prędkości biegu w jaskini. Wskaż wartość do zmiany i pokaż, jak sprawdzisz wpływ na sterowanie. Nie zamawiaj grafiki.

W [runner.gd](runner.gd) jest wspólny ruch pieszo, a w [canopy.gd](canopy.gd) lot. W [waves.gd](waves.gd) są reguły walk w jaskini, a w [grotto.gd](grotto.gd) jej budowa. Dzięki temu zmiana koloru skał nie wymaga edycji reguł walki.

**Herdr** jest opcjonalny. Z `herdr --version` sprawdź instalację. `herdr --session akademik` uruchamia sesję. W jednym panelu uruchom `omp`, w drugim testy z tego samego katalogu. Po odłączeniu wróć przez `herdr session attach akademik`.

## Testy i homelab

Po imporcie zasobów uruchom scenariusze z katalogu projektu:

```sh
godot --headless --path . --fixed-fps 30 --quit-after 8500 --script res://check_forest.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check_hunt.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check_menu.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check_trials.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check_gravity.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check_waves.gd -- --shots
godot --headless --path . --fixed-fps 30 --script res://check_plaza.gd -- --shots
godot --headless --path . --fixed-fps 30 --script res://check_ocean.gd -- --shots
godot --headless --path . --fixed-fps 30 --script res://check_ocean.gd -- --shots --skip-loot
godot --headless --path . --fixed-fps 30 --quit-after 27000 --script res://waves_replay.gd -- --shots
```

Szukaj `failed=0` oraz `WAVES: won`. `check_menu.gd` sprawdza wybór poziomu i pauzę na każdej mapie, a `check_trials.gd` między innymi skrót **T → 7** i powrót do gry bez ułatwień. `check_plaza.gd` sprawdza pościg, kopanie, lot, ukrytą broń, powtórkę i pokonanie siedmiu bestii oraz ich hord. `check_ocean.gd` sprawdza sześć starć w drodze na dno i obie bestie na dnie. Wersja z `--skip-loot` omija dodatkowe bronie. Ostatni skrypt przechodzi oba szlaki z włączoną nieśmiertelnością, wyłącza ją przed pierwszą falą, leci do zamku i przez Złoty plac dociera na ocean. Samo zamknięcie procesu nie wystarcza. Test bez okna nie sprawdzi wyglądu skóry i cieni.

Na maszynie z grafiką możesz z tej samej trasy nagrać film. Zostaw miejsce na duży plik AVI. FFmpeg jest potrzebny tylko do konwersji.

```sh
godot --path . --fixed-fps 30 --write-movie ../runda.avi --quit-after 27000 --script res://waves_replay.gd -- --shots --film
ffmpeg -i ../runda.avi -c:v libx264 -pix_fmt yuv420p -crf 21 -c:a aac -movflags +faststart ../runda.mp4
```

W homelabie zacznij od jednego zadania: pobierz zaakceptowany commit do izolowanego katalogu, zaimportuj zasoby i przejdź trasę. Zapisz identyfikator commitu, wersję Godota, wynik i kadr przy wylocie jaskini. Nie udostępniaj takiej maszynie tokenów do zakupów ani konta z prawem zapisu do repo. Porównuj klatki z tego samego momentu, zanim zlecisz kolejną zmianę.
