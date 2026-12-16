# AkademikShooter • Ostatni termin

Ucieknij z akademika i dotrzyj na politechnikę. Do wyboru masz kampanię, dwa tryby przetrwania i galerię postaci 3D. Gra zawiera intensywne błyski światła i sceny przemocy.

## Uruchomienie

1. Sklonuj projekt albo rozpakuj cały ZIP. Pobierz [Godot 4.7.2 Standard](https://godotengine.org/download/archive/) dla swojego systemu. Wersja .NET nie jest potrzebna.
2. W menedżerze projektów wybierz **Importuj**, wskaż `project.godot` i poczekaj na import modeli. W edytorze naciśnij **F5**.
3. **Enter** rozpoczyna grę, **Esc** wstrzymuje. Gra działa offline. Nie potrzebujesz konta AI ani klucza API.

Masz `godot` w PATH? W katalogu z `project.godot` wykonaj:

```sh
godot --headless --path . --import
godot --path .
```

Na macOS zamiast `godot` możesz też użyć `/Applications/Godot.app/Contents/MacOS/Godot`. `godot --path . -- --campus` zaczyna od punktu kontrolnego na drugim poziomie. Naciśnij **Enter**, żeby ruszyć. `godot --path . -- --local` włącza prostsze modele zamiast domyślnych Hero. Obie opcje można łączyć po `--`.

## Menu

**Enter** uruchamia kampanię, **N** Nocną listę, **F** Oblężenie, a **Tab** galerię. Sprzęt i ulepszenia nie przechodzą między trybami.

### Ostatni termin

Noc w akademiku. Zdobądź klucz, zalicz trzy egzaminy i zdąż na Politechnikę, zanim dopadnie Cię dziekan. Dwa poziomy po cztery minuty.

- **WASD** i mysz: ruch i rozglądanie się. **Shift**: bieg. Podejdź do przedmiotu, popatrz na niego i naciśnij **E**. **F** rozbija oznaczone przedmioty, niektóre wymagają dwóch uderzeń.
- Pokój **217**: otwórz żółtą skrzynkę i weź klucz. W **218** włącz prąd. Wróć do korytarza i otwórz świetlicę.
- **1**: aparat, **2**: projektor, **LPM**: błysk, **R**: przeładuj. Błysk zatrzymuje goniących. Dziekan szybko odzyskuje równowagę.
- Przy każdym z trzech terminali naciśnij **E** i zostań w pobliżu przez 4 sekundy. Możesz się odwrócić. Odejście zatrzymuje odliczanie; wróć i naciśnij **E**, żeby je wznowić.
- Po trzecim zaliczeniu dziekan przemienia się w bestię. Dostajesz **Supernową**. Jeśli zmienisz sprzęt, wróć do niej klawiszem **3**. Trzy błyski skierowane na bestię łamią pieczęcie. Przy schodach naciśnij **E**.
- **Politechnika**: otwórz główne wejście. Na krużganki nie wejdziesz. Traf błyskiem w trzy świecące pola pod każdą galerią. Po upadku trzeciej pojawi się Rektor Czasu. Potrzeba sześciu trafień. Omijaj świetlne kule. Po porażce **Enter** powtarza ten poziom.

To fikcyjna uczelnia z motywami [Gmachu Głównego PG](https://pg.edu.pl/biblioteka-pg/kultura-i-edukacja/spacery-historyczne/spacery-historyczne-opisy-miejsc), nie model geodezyjny. Pola galerii, część okładzin, ławki, donice i rumowisko można rozbić. Obrys budynku pozostaje stały.

### Nocna lista

W menu naciśnij **N**, żeby zagrać w osobną rundę na kampusie. Od startu ściga Cię 240 nieumarłych. Przebiegnij przez główne wejście, zbierz **trzy złote pieczęcie** na dziedzińcu i wróć do bramy, przy której zaczynasz. Strzałka pokazuje drogę. Nie musisz pokonać całej hordy. W tej rundzie widać krew i odpadające części ciał.

- **WASD** i mysz: ruch i widok. **Shift**: sprint. **Spacja**: skok. W locie możesz skręcać i przyspieszać. Obserwuj znaki demonów i przeskakuj falę dźwiękową.
- **Q**: unik o około 3 m w kierunku **WASD**, bez kierunku — w przód. Działa też w powietrzu. Przy celowniku widać, kiedy możesz powtórzyć ruch (co 1,5 s). Podczas uniku nadal można oberwać.
- Przedmioty zbierasz w biegu. Wybierz zebrany sprzęt klawiszami **1–4** i użyj **LPM**. **1**: łom, każdy kolejny skraca przerwę między zamachami. **2**: Miecz widmowy trafia wielu nieumarłych jednym łukiem. **3**: Gwiazdy przeskakują między celami. **4**: Karabin iskrowy, przytrzymaj **LPM**, by podtrzymać strumień magicznych iskier.
- **PPM**: Supernowa odpędza hordę wokół Ciebie i zużywa jeden ładunek. Apteczka przywraca do 50 punktów kondycji.
- **Esc** wstrzymuje i wznawia rundę. Po wygranej lub porażce **Enter** zaczyna ją od nowa. **M** w pauzie lub po rundzie wraca do menu.

### Oblężenie

W menu naciśnij **F**. Najpierw przebij się przez akademik, potem przez plac i dziedziniec politechniki. Na każdej mapie pierwszą falę zaczyna **60 zombie**. Pokonaj **20**, by ruszyło kolejnych **80**. Pokonaj jeszcze **35**, a dołączy **100**. Po **50** kolejnych pokonanych zapali się brama. Dobiegnij do niej, zanim dopadną Cię pozostali. Nie ma limitu czasu. Licznik zeruje się z każdą falą, nawet po dużym wybuchu.

Z parteru od razu możesz wybiec **na podwórze między blokami** i wrócić do środka. Brama na politechnikę stoi po drugiej stronie podwórza. Od drugiej fali obserwuj okna na piętrach: część hordy wyskakuje z nich prosto na plac.

Na końcu głównego korytarza podnieś **runę**. Podejdź do popękanej ściany po lewej lub prawej stronie wyjścia, spójrz na nią i naciśnij **E**. Przez wyłom możesz uciec, ale zombie też skorzystają ze skrótu. Runa nie jest potrzebna do otwarcia bramy.

Sterowanie i sprzęt **1–4** jak w „Nocnej liście”. Szukaj też trzech artefaktów. **5** — Pryzmat razi wachlarzem światła przed Tobą. **6** — Dzwon działa we wszystkich kierunkach z bliska. **7** — Kometa wybucha wśród nieumarłych po trafieniu. W akademiku zajrzyj po Dzwon i Kometę do bocznych skrzydeł. Naciśnij **LPM**, by użyć wybranego artefaktu. Dolny pasek pokazuje, kiedy znów będzie gotowy.

Na kampus przenosisz sprzęt i niewykorzystane ładunki. Kondycja wraca do 100. Po porażce **Enter** powtarza bieżącą mapę z jej początkowym wyposażeniem. Punkt kontrolny działa tylko w tym biegu: **M** z pauzy lub wyniku wraca do menu i porzuca postęp. Po wygranej **Enter** zaczyna od akademika.

### Jak porównać dwie wersje postaci

Z menu wejdź do galerii przez **Tab**. Wciśnij **1** i **Spację**, obróć portiera lekko bokiem. **H** przełącza zestaw dla całej obsady. Przyjrzyj się powiekom, włosom, szwom rękawa i temu, czy głowa siedzi na szyi. Następnie wybierz **2**, wznów ruch i obejrzyj krok z boku. Z dystansu **3** spróbuj rozpoznać postać tylko po sylwetce.

**← / →** zmieniają postać, **A/D** lub przeciągnięcie myszą obraca ją, **L** przełącza oświetlenie materiału, **C** przełącza cień. **Tab** zamyka podgląd. Modele można zmieniać tylko przed startem, żeby podmiana nie przerywała pościgu. Kamera i otoczenie są te same, ale obie metody mają różne szkielety i animacje. To porównanie całych postaci, nie samych tekstur.

## Od pomysłu do człowieka w korytarzu

1. **Ustal wzorzec.** Zanim zamówisz ruch, określ zawód, wiek, sposób chodzenia i jeden detal czytelny z końca korytarza. U portiera to przechylona głowa, pasiasty sweter i żółty identyfikator. W [art](art) są oryginalne obrazy i prompty. Kolejne postacie zestawiaj z pierwszym zaakceptowanym wzorcem, nie z ostatnią generacją.
2. **Sprawdź bryłę.** Zwykła płaska ilustracja nie wystarczy do obrotu. W lokalnym wariancie Python, NumPy, OpenCV i SciPy posłużyły do dopasowania przekrojów głowy, tułowia i kończyn, nałożenia zdjęć syntetycznych z kilku stron na atlas i zapisania siatki ze szkieletem do [GLB](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_3d_scenes/available_formats.html). To szybki sposób na prototyp. Dłonie, włosy i łączenia materiałów w profilu zdradzają uproszczenia.
3. **Porównaj z rekonstrukcją.** W [Ludo Hero](https://ludo.ai/docs/3d-generator/image-to-3d-character) użyliśmy zaakceptowanego frontu, docelowo 70 tys. trójkątów i materiału PBR 2048. Sprawdź najpierw cztery strony postaci. Odrzuć zrośnięte ręce, podwójne akcesoria lub błędne proporcje, zanim zapłacisz za szkielet. Plecy wygenerowane z jednego ujęcia są interpretacją.
4. **Przywróć rysy.** Wyrenderuj przód bez perspektywy. Porównaj środki oczu, czubek nosa i usta z oryginałem. Dopasuj położenie tych czterech punktów, przenieś szczegóły na przednią część mapy koloru i wygaszaj je przed skroniami. Nie maluj nowej twarzy na profilu. Zostaw mapy wypukłości i szorstkości do oświetlenia przez silnik.
5. **Nadaj ciężar.** W Hero szkielet ma 22 kości. Presety `idle_injured`, `walk_limp`, `status_confused` wyeksportowaliśmy jako `idle`, `walk`, `stun`. W obu zestawach te same trzy nazwy obsługuje [figure.gd](figure.gd). Przeskaluj siatkę, szkielet i ruch razem. Portier mierzy 1,79 m. W każdej klatce sprawdź najniższy punkt buta po ugięciu kości. Przesuwaj postać w świecie tylko raz, w kodzie gry. Ogranicz niezamierzony dryf i nadmierny skłon głowy.
6. **Oceń w grze.** Najpierw porównaj materiał bez światła, potem światło górne, odbite i cień przy stopach. Obejrzyj chód, zatrzymanie i reakcję na błysk. Pojedynczy ładny portret nie zalicza tego testu. To modele do gry, bez animacji mimiki i symulacji tkaniny.

W repo są gotowe modele [lokalne](models) i [Hero](hero), nie konta, surowe zadania ani skrypty zakupowe. W tym eksperymencie budżet Hero na postać wyniósł 15 kredytów za bryłę, 1 za szkielet i 3 × 0,5 za ruch, łącznie 87,5 za pięć postaci. To nie jest gwarancja ceny. Przed zamówieniem sprawdź [API](https://api.ludo.ai/api-documentation#tag/3D-Models/operation/create3DModel), prawa do obrazów i [warunki Ludo, zwłaszcza §6.3 i §6.7](https://ludo.ai/terms-of-service). Nie przesyłaj poufnych materiałów. Silnik nie łączy się z usługą.

## Jak pracuję z Astrą w terminalu

Raz zapisuję stałe granice w [AGENTS.md](AGENTS.md). Po powtarzającym się problemie tworzę `skills/nazwa/SKILL.md`. W nagłówku daję nazwę i opis sytuacji, która ma uruchomić instrukcję. W treści zapisuję dane wejściowe, kroki, moment mojej decyzji i konkretny dowód, że działa. W projekcie są trzy przykłady zaadaptowane do akademika:

- [task-flow](skills/task-flow/SKILL.md): co gracz robi, co widzi i jak sprawdzić porażkę. Przykład: klucz musi być osiągalny po rozbiciu skrzynki.
- [fairytale-look](skills/fairytale-look/SKILL.md): pilnowanie kierunku światła, palety i stylu względem jednego wzorca.
- [create-character](skills/create-character/SKILL.md): opis postaci, wybór wyglądu, budżet, ruch i odbiór w grze, w tej kolejności.

Jeżeli masz skonfigurowane `omp` i dostęp do modelu, uruchom w katalogu projektu:

```sh
omp models find gpt-6.3-astra
omp --model openai-codex/gpt-6.3-astra --approval-mode always-ask --skill skills/task-flow --skill skills/create-character --skill skills/fairytale-look
```

Jeżeli wyszukiwanie nie pokazuje tego modelu, użyj dostępnego identyfikatora. Instrukcje możesz też przeczytać i wkleić do innego narzędzia. Przykładowe pierwsze zadanie:

> Przeczytaj AGENTS.md i task-flow. Spraw, żeby portier dochodził do drzwi wolniej. Nie zmieniaj pozostałych postaci, czasu rundy ani animacji. Wskaż jedną wartość do zmiany i pokaż, jak sprawdzisz wpływ na rozgrywkę. Nie zamawiaj grafiki.

W [figure.gd](figure.gd) szukaj `speed` w `CAST`. W [gear.gd](gear.gd) zobacz, jak trzy różne urządzenia korzystają z jednej pary dłoni. W [finals.gd](finals.gd) są reguły drugiego poziomu, a w [campus.gd](campus.gd) jego budowa. Dzięki temu zmiana koloru cegły nie wymaga edycji reguł finału.

**Herdr** jest opcjonalny. Z `herdr --version` sprawdź instalację. `herdr --session akademik` uruchamia sesję. W jednym panelu uruchom `omp`, w drugim testy z tego samego katalogu. Po odłączeniu wróć przez `herdr session attach akademik`.

## Testy i homelab

Po imporcie zasobów uruchom poniższe scenariusze, następnie powtórz kampanię z `--local` po `--`:

```sh
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://check.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 3900 --script res://replay.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 9000 --script res://horde_replay.gd -- --shots
godot --headless --path . --fixed-fps 30 --quit-after 9000 --script res://waves_replay.gd -- --shots
```

Pierwszy skrypt sprawdza m.in. blokady, egzaminy, pauzę i porażki. Drugi przechodzi kampanię przez symulację klawiszy i myszy. Trzeci tak samo przechodzi sześć fal „Oblężenia”. Szukaj `CHECK: failed=0`, `REPLAY: won` i `WAVES: won` z `failed=0`. Samo zamknięcie procesu nie wystarcza. Test bez okna nie sprawdzi wyglądu skóry i cieni.

Na maszynie z grafiką możesz z tej samej trasy nagrać film. Zostaw miejsce na duży plik AVI. FFmpeg jest potrzebny tylko do konwersji.

```sh
godot --path . --fixed-fps 30 --write-movie ../runda.avi --quit-after 3900 --script res://replay.gd -- --shots
ffmpeg -i ../runda.avi -c:v libx264 -pix_fmt yuv420p -crf 21 -c:a aac -movflags +faststart ../runda.mp4
```

W homelabie zacznij od jednego zadania: pobierz zaakceptowany commit do izolowanego katalogu, zaimportuj zasoby i przejdź trasę. Zapisz identyfikator commitu, wersję Godota, wynik i kadr spod 217. Nie udostępniaj takiej maszynie tokenów do zakupów ani konta z prawem zapisu do repo. Porównuj klatki z tego samego momentu, zanim zlecisz kolejną zmianę.
