# Ostatni termin — zasady pracy nad grą

## Przed zmianą

1. **Zacznij od gracza.** Zapisz oczekiwany efekt i przykład, który ma pozostać bez zmian. „Przytrzymuję ruch w galerii; czas ucieczki nie płynie”.
2. **Znajdź właściciela.** Sprawdź scenę, wywołania i test zachowania. Najpierw wykorzystaj funkcję, scenę lub zasób, które już rozwiązują ten problem.
3. **Zmieniaj jedną rzecz naraz.** Nie łącz zmiany reguł pościgu z wymianą modelu. Inaczej porównanie dwóch wersji traci sens.

## Granice w Godocie

4. **Jeden właściciel stanu.** Runda rozstrzyga, czy zaliczono egzamin. HUD odczytuje wynik. Drugi licznik w HUD rozjedzie się z grą po pauzie lub restarcie.
5. **Oddziel wygląd od zasad.** `figure.gd` odpowiada za pozę i klipy, `routes.gd` za drogę, `dorm.gd` za przestrzeń, `gear.gd` za dłonie i sprzęt. Wymiana GLB nie może zmieniać obrażeń, kolizji ani celu gry.
6. **Przekazuj tylko potrzebne dane.** Wywołaj `pose(delta, viewer, moving)`, zamiast dawać modelowi dostęp do drzewa całej gry. Do bezpośredniego polecenia użyj metody, do powiadomienia niezależnych odbiorców — sygnału.
7. **Zmieniaj stan instancji, nie wspólnego zasobu.** Zanim zmienisz materiał jednej postaci, utwórz jej lokalne nadpisanie. Sprawdź, czy podgląd w galerii nie zmienia reszty obsady.

## Jak uniknąć kolejnego wielkiego `arms`

8. **Wspólna konstrukcja, różne parametry.** W `gear.gd` trzy urządzenia korzystają z jednego `_rig`. `_hands()` wywołujesz raz, a `side` ustala stronę. Nowy przedmiot dostaje własny uchwyt, nie kolejną kopię ramion.
9. **Dane to nie instrukcja montażu.** Kształt i ruch zapisz w modelu, współczynniki w krótkim profilu. Gdy wklejasz kolejne setki współrzędnych do zmiennej, wyprowadź geometrię do zasobu, a w kodzie zostaw wybór zasobu i transformację.
10. **Wyodrębniaj po odpowiedzialności.** Jeśli poprawka wymaga edycji dwóch identycznych algorytmów, zostaw jeden. Jeżeli funkcja rozstrzyga zasady, aktualizuje geometrię i rysuje komunikat, rozdziel te operacje. Dwie podobne linie nie wymagają fabryki.
11. **Nazwij znaczenie, nie długość.** `exam_left` i `round_time` opisują różne zegary. Unikaj pakietów `data`, `stuff`, `params` oraz równoległych list, które trzeba ręcznie synchronizować. Jedna postać to jeden wpis.
12. **Przygotuj raz, poruszaj wielokrotnie.** Importuj siatkę przed grą, twórz węzły na wejściu do sceny. W klatce zmieniaj pozę lub transformację. Mierz koszt w profilerze przed dodaniem cache.

## Przed oddaniem

13. **Sprawdź błąd i powrót.** Dla nowego celu przetestuj właściwą kolejność, próbę pominięcia, ponowne użycie oraz pauzę. Uruchom odpowiednie komendy z [README](README.md) i sprawdź wynik, nie tylko kod wyjścia.
14. **Obejrzyj zmianę w ruchu.** Przód, profil, plecy, stopy, zatrzymanie i powrót do pościgu w świetle gry. Poprawny import nie dowodzi poprawnego wyglądu.
15. **Oddaj małą zmianę.** Usuń zastąpioną ścieżkę i zbędne kopie. W commicie umieść kod, wyniki potrzebne do gry oraz źródła, do których masz prawa. Pliki robocze, dane logowania i cache pozostają lokalne.
