# Changelog — Game for Dunia

> Zasada na przyszłość: przy każdym kolejnym wydaniu dopisz nową sekcję na górze tego pliku oraz w `scripts/core/patch_notes.gd` (`PatchNotes.ENTRIES`), aby ekran **Patch Notes** w Ustawieniach był zawsze aktualny.

## v0.8.6-beta-hotfix
- Naprawiono generowanie biomów w `InfiniteHighway.set_biome()` — usunięto filtr `position.z >= -95.0`, dzięki czemu dalsze segmenty autostrady nie zostają w poprzednim biomie (Zrujnowane Miasto) w tle ani na starcie poziomu.

## v0.8.6-beta
- Zmniejszono knockback przeciwników (`0.012` Tank/Tarczownik, `0.025` pozostali) i całkowicie wyłączono go dla Bossów (`0.0`) w Endless i kampanii.
- Wyłączono **Granatnik** (`weapon_id == 3`) ze spawnu, menu i zapisu ze względu na obciążenie urządzeń mobilnych.
- Podniesienie innej broni na drodze pauzuje grę i pokazuje okno z propozycją wymiany (`WEŹ` / `ZOSTAW`); przy tej samej broni okno się nie pojawia.
- Głęboka optymalizacja CPU/GPU/pamięci: `Camera3D.far = 125.0`, `ambient_light_source = 2`, `O(1)` `ObjectPool.release()`, usunięcie `transparency` przy śmierci zombie i `rim_enabled`, budowanie tylko aktywnego skina na żołnierzach, statyczny cache siatek/materiałów w `HighwaySegment`, `GiantSquadUnit`, `GiantPedestal` i `PowerUpCrate`, bezalokacyjny `_trigger_chain_lightning`, `O(1)` `get_alive_enemy_count()`, leniwa przebudowa odległych segmentów przy zmianie biomu oraz cache tekstów HUD/`Label3D`.

## v0.8.5-beta-hotfix
- Naprawiono przegrzewanie telefonu, spadki klatek przy Granatniku i crashe w długim Endless: dodano cooldown wibracji w `AudioManager.vibrate()` (`140 ms`), limit wywołań `_trigger_aoe_explosion` (`6`/klatkę), throttling efektów eksplozji (`0.12 s`) oraz ograniczono nadmiarowe napisy `BOOM!`.
- Naprawiono odmrażanie przeszkód, bramek i zombie po pokonaniu Mini-Bossa w trybie Endless (`LaneObjectSpawner.unfreeze_scrolling`).
- Dodano twardy limit rozrostu pul (`ObjectPool.max_size = 320`) oraz obniżono `MAX_ALIVE_ZOMBIES` z `68` do `54` dla niższej temperatury CPU/GPU na Androidzie.

## v0.8.5-beta
- Naprawiono aktualizację pasków zdrowia przy otrzymywaniu obrażeń dla wszystkich typów przeciwników (`apply_damage` w `zombie_unit.gd` nie ogranicza już odświeżania do Tanka).
- Optymalizacja trybu Endless na wysokich falach (limit `68` żywych zombie naraz, Z-buckety w `_trigger_aoe_explosion` i `_trigger_chain_lightning`, limit przebicia z perków `+4`).
- Zbalansowano trudność w Endless: wykładniczy wzrost HP od 9. fali, pojawianie się Nosicieli (`CARRIER`) od 4. fali, rosnąca prędkość autostrady, Mini-Boss co 5. falę oraz rzadsze/słabsze perki od 8. fali.

## v0.8.4-beta-hotfix
- Znacznie ograniczono częstotliwość pojawiania się bram ze znakami drogowymi nad autostradą (`randf() < 0.08` oraz 8-segmentowy cooldown zapobiegający pojawianiu się bram pod rząd).

## v0.8.4-beta
- Dodano 3 nowe biomy zmieniające się co 20 poziomów (cykl 8 biomów): **Neonowa Metropolia** (`101–120`), **Zarośnięta Dżungla** (`121–140`) oraz **Kryształowa Pustka** (`141–160`).
- Nowa sceneria 3D, drogi, krawężniki, światła oraz cząsteczki pogody dla nowych biomów: cyber-wieże, hologramowe billboardy, neony i iskry; palmy, zarośnięte ruiny świątyń i świetliki; kryształowe formacje, kratery, obeliski i gwiezdny pył.
- Wzbogacono oprawę graficzną 3D autostrady i istniejących biomów: odblaski na pasach, pęknięcia nawierzchni, bramy z oznakowaniem oraz detale dachów w Zrujnowanym Mieście; słupy i łuki skalne na Pustyni; kryształy lodu i zaspy w Arktyce; beczki hazmat i rurociągi w Toksycznych Bagnach; szczeliny magmy i gejzery w Wulkanicznej Otchłani.
- Zaktualizowano kałuże biomowe (`LaneObjectSpawner`) i zoptymalizowano wszystkie nowe obiekty pod kątem urządzeń mobilnych (statycznie cache'owane siatki/materiały, bez cieni na drobnych rekwizytach).

## v0.8.3-beta
- Czerwony pasek zdrowia wyświetla się teraz nad każdym przeciwnikiem (wielkość i wysokość dopasowane do typu zombie) oraz poprawnie maleje wraz ze spadkiem HP (`billboard_keep_scale = true`, wyrównanie do lewej).
- Optymalizacja HUD (`_update_hud` ograniczone do 10 Hz w `_process`) oraz usunięcie alokacji tablicy `spread_dirs` przy każdej salwie.
- Optymalizacja kolizji oddziału z zombie (wykorzystanie Z-bucketów i bufora pozycji żołnierzy) oraz throttling i `O(1)` swap-and-pop w `_prune_freed` spawnera.
- Ukrywanie pasków HP dla odległych zombie we mgle (`z < -42 m`) do momentu zbliżenia lub trafienia.

## v0.8.2-beta
- Znacznie ograniczono częstotliwość pojawiania się czerwonych pól AoE pod graczem (globalny cooldown ataków Plujki `2.8 s`, rzadszy spawn Plujek `5%`, dłuższe ostrzeżenie `1.55 s`).
- Plujki zatrzymują się bliżej oddziału (`-12.5 m` zamiast `-18 m`), dzięki czemu każda broń (w tym Strzelba) może je zestrzelić.
- Czerwone pola nie mogą pokryć wszystkich 3 pasów jednocześnie (limit 2 stref naraz) ani nakładać się na ten sam pas — zawsze pozostaje co najmniej 1 bezpieczny pas.
- Zbalansowano odstępy między specjalnymi atakami strefowymi Bossów (`4.8 s` / `3.6 s` w szale).

## v0.8.1-beta
- Ulepszona grafika 3D pól na ziemi (strefy przyspieszenia oraz kałuże kwasu, lawy i lodu).
- Zamiast bramki z bronią pojawia się teraz obracający się model 3D konkretnej broni do zebrania.
- Pola na ziemi nie mogą już na siebie nachodzić.
- Bardziej szczegółowe skiny oddziału (ekwipunek, gogle, szale, pancerz i elementy cybernetyczne).

## v0.8.0-beta
- Wydłużono wszystkie poziomy 1.2×, a od 3. poziomu co piąty poziom (3, 8, 13, 18...) jest 2× dłuższy.
- Zbalansowano istniejące bronie (Strzelba, Laser) oraz dodano 3 nowe (Granatnik, Łuk Elektryczny, Minigun) jako taktyczne alternatywy zbliżone siłą do Karabinu.
- Dodano 3 nowych przeciwników (**Tarczownik**, **Plujka**, **Nosiciel**) i 2 nowych Bossów (**Lodowy Golem**, **Mechaniczny Buldożer**).
- Dodano **Zrzuty zaopatrzenia (Airdrop)**, **Specjalistów** (Medyk, Saper, Zwiadowca), **ruchome bramki**, **bramki zamiany broni**, **strefy przyspieszenia** i **kałuże biomowe**.
- Dodano **Prestiż / Odrodzenie** (od poziomu 50), **Skiny oddziału**, **Bestiariusz**, **Wyzwania Dnia** oraz tryb **Boss Rush** (od poziomu 10).

## v0.7.5-beta
- Naprawiono krytyczny błąd startu rundy (`base_spawn_interval`), przez który w wersji Normalnej i Dev nie pojawiały się obiekty ani strzały.
- Zastąpiono listę guzików wyboru poziomu wbudowaną klawiaturą numeryczną w grze (w trybie normalnym z blokadą do `unlocked_level`, w trybie Dev dowolny poziom do `999999`).
- Nieskończona progresja poziomów z przyspieszającą krzywą trudności na wysokich etapach.

## v0.7.4-beta
- Dodano automatyczne sprawdzanie aktualizacji przy uruchomieniu gry (przez GitHub Releases API) oraz przycisk **Sprawdź aktualizację** w Ustawieniach.
- Dodano okno nowej wersji z opisem zmian, rozmiarem pliku i przyciskiem **Pobierz i zainstaluj** (otwierającym bezpośredni plik `.apk` do aktualizacji w miejscu z zachowaniem zapisu).
- Włączono uprawnienie `INTERNET` w szablonie eksportu Androida.

## v0.7.3-beta
- Zmieniono skalowanie obrażeń po przekroczeniu limitu 30 żołnierzy na malejące przyrosty oraz wyświetlanie jako mnożnik z przecinkiem (np. `DMG x1,42`).
- Osłabiono bonusy z bramek modyfikatorów i wprowadzono malejący przyrost z kolejnych trafień pociskami.
- Pasek postępu na górze poziomu pokazuje teraz procent zabitych lub znikniętych przeciwników zamiast wygenerowanego dystansu.
- Nazwa pobieranego pliku APK zawiera teraz numer wersji (`game-for-dunia-v0.7.3-beta.apk`).

## v0.7.2-beta
- Wzbogacono biomy o szczegółowe obiekty 3D (kaniony, kaktusy, lodowce, ośnieżone sosny, jeziora kwasu, silosy, rzeki lawy i iglice) oraz lekkie cząsteczki pogody.
- Po wyjściu z Trybu Dev wszystkie kupione w nim ulepszenia i poziom wracają do stanu sprzed jego włączenia.
- Naprawiono przeskakiwanie tła po zakupie ulepszeń lub odebraniu nagrody z misji.

## v0.7.1-beta
- Dodano ukryty Tryb Deweloperski (nielimitowane złoto, wszystkie bronie i swobodny wybór poziomu) z opcją powrotu do wersji normalnej.

## v0.7.0-beta
- Dodano 4 nowe biomy zmieniające się co 20 poziomów: **Pustynna Autostrada** (21–40), **Arktyczna Zamieć** (41–60), **Toksyczne Bagna** (61–80), **Wulkaniczna Otchłań** (81–100).
- Wydłużono Gorączkę Złota — runda bonusowa i zwykłe poziomy kończą się dopiero po zebraniu lub zniknięcia całego złota.
- Żetony ulepszeń pojawiają się na wszystkich 3 pasach we wczesnej/środkowej fazie biegu (bez pauzowania gry i bez nakładania na bramki).
- Dodano 4-stronicowy samouczek z grafikami dla nowych graczy przy pierwszym uruchomieniu.
- Dodano ekran **Patch Notes** w Ustawieniach z historią wszystkich wersji.

## v0.6.0-beta
- Pojedynki z Bossami na środku autostrady z zatrzymaniem scrollowania i powtarzaną animacją ataku.
- Wyskakujące ostrzeżenie przed rundą z Bossem (pomijane kliknięciem lub po 4,5 s).
- 3 warianty Bossów (Kolos, Miotacz, Nekromanta), faza szału poniżej 40% HP i czerwone strefy AoE na pasach.
- Slow-motion przy dobiciu Bossa oraz bonusowa runda Gorączka Złota.
- Wybuchowe beczki na pasach, pasek Adrenaliny (Gorączka Ognia), paski HP 3D nad Tankami/Barykadami i odblokowywane bronie (Karabin / Strzelba / Laser).

## v0.5.3-beta
- Ustawienia jakości grafiki (Niska / Średnia / Wysoka) oraz limitu FPS (30 / 45 / 60 / Bez limitu).
- Optymalizacja termiczna CPU/GPU: redukcja cieni, throttling cyklu dnia/nocy i odległych zombie, pooling popupów.

## v0.5.2-beta
- Stały klucz podpisujący Android APK (`ANDROID_KEYSTORE_BASE64`) umożliwiający aktualizację gry w miejscu bez utraty zapisu.

## v0.5.1-beta
- Wolniejsze, precyzyjniejsze sterowanie oraz nieruchome bramki, złoto i przeszkody na drodze.
- Zombie i Bossowie maszerują bezpośrednio w stronę gracza po swoim pasie.

## v0.5.0-beta
- Naprawiono działanie pauzy podczas poziomu.
- Spokojniejsza muzyka tła bez drażniących pisków.
- Odświeżone modele 3D jednostek, zrujnowane miasto i autostrada oraz graficzne UI 9-patch.

## v0.4.1-beta
- Nowe modele 3D żołnierzy, gigantów i zombie, limit oddziału do 30 jednostek (start od 1) i widoczna tarcza.
- Cykl dnia i nocy oraz spójny styl UI Tactical Arcade.

## v0.4.0-beta
- Automatyczny zapis lokalny między instalacjami i wersjami (`user://` + `Documents/GameForDunia` + schowek).
- Animacja śmierci Bossa przed ekranem Zwycięstwa / Porażki.

## v0.3.0-beta
- Niska kamera nad jezdnią, mgła liniowa ukrywająca horyzont i 5 proceduralnych tekstur budynków.

## v0.2.0-beta
- Krótszy zasięg strzału + ulepszenie zasięgu, losowe pasy dla wrogów i bramek, rekrutowani Giganci w oddziale.
- Koniec poziomu dopiero po pokonaniu wszystkich wrogów, brak złota w Endless i droższe ulepszenia.

## v0.1.0-beta
- Pierwsze wydanie grywalne APK: 3-pasowa autostrada, hordy zombie, Bossowie co 5 poziomów, 3 typy Gigantów, Power-Upy, Misje, tryb Endless, audio BGM/SFX i strona Credits.
