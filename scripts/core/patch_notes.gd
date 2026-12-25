class_name PatchNotes
extends RefCounted
## Centralized in-game Patch Notes registry for every released and upcoming version.
## Prepend new entries to ENTRIES whenever a new version is prepared or released.

const ENTRIES: Array[Dictionary] = [
	{
		"version": "v0.8.6-beta-hotfix",
		"notes": [
			"Naprawiono generowanie biomów na dalszych segmentach autostrady (wszystkie segmenty aktualizują biom natychmiast po przełączeniu poziomu/biomu)",
		],
	},
	{
		"version": "v0.8.6-beta",
		"notes": [
			"Znacznie zmniejszono odrzut (knockback) wrogów i całkowicie wyłączono go dla Bossów w obu trybach",
			"Wyłączono Granatnik w walce, na drodze oraz w menu wyboru broni (zbyt obciążający dla Androida)",
			"Podniesienie innej broni zatrzymuje teraz grę i wyświetla okno z propozycją wymiany (WEŹ / ZOSTAW)",
			"Szeroki pakiet optymalizacji na Androida: skrócenie zasięgu kamery do 125m, usunięcie transparency przy śmierci zombie, tylko aktywny skin na żołnierzach, cache siatek/materiałów w cokołach, gigantach, strefach i segmencie drogi, O(1) ObjectPool oraz bezalokacyjny Łuk Elektryczny",
		],
	},
	{
		"version": "v0.8.5-beta-hotfix",
		"notes": [
			"Naprawiono przegrzewanie, spadki FPS przy Granatniku i crashe w Endless (dodano cooldown wibracji na Androidzie, limit eksplozji AoE na klatkę i throttling napisów BOOM!)",
			"Naprawiono zamrożone obiekty i zombie na drodze po pokonaniu Mini-Bossa w Endless (odmrażanie spawnera)",
			"Ograniczono maksymalny rozmiar pul obiektów (ObjectPool max_size) oraz obniżono limit żywych zombie w fali do 54 dla lepszej wydajności mobilnej",
		],
	},
	{
		"version": "v0.8.5-beta",
		"notes": [
			"Naprawiono aktualizację pasków zdrowia przy obrażeniach dla wszystkich typów przeciwników (nie tylko Tanka)",
			"Optymalizacja Endless na wysokich falach (limit 68 żywych zombie, Z-buckety dla wybuchów/łuku, limit przebicia +4)",
			"Mocniejsze skalowanie trudności w Endless: szybszy wzrost HP od 9. fali, Nosiciele od 4. fali, rosnące tempo autostrady i Mini-Boss co 5. falę",
			"Zbalansowano częstotliwość i moc perków w trybie Endless",
		],
	},
	{
		"version": "v0.8.4-beta-hotfix",
		"notes": [
			"Znacznie ograniczono częstotliwość pojawiania się bram ze znakami nad autostradą oraz dodano cooldown między nimi",
		],
	},
	{
		"version": "v0.8.4-beta",
		"notes": [
			"Dodano 3 nowe biomy zmieniające się co 20 poziomów: Neonowa Metropolia (101-120), Zarośnięta Dżungla (121-140) i Kryształowa Pustka (141-160)",
			"Nowa sceneria 3D i cząsteczki pogody dla nowych biomów: cyber-wieże, hologramy i iskry neonów; tropikalne palmy, ruiny świątyni i świetliki; fioletowo-cyjanowe kryształy, monolity i gwiezdny pył",
			"Wzbogacono grafikę 3D autostrady oraz wszystkich istniejących biomów (odblaski i pęknięcia na jezdni, klimatyzatory/anteny/wieże ciśnień na wieżowcach, słupy telegraficzne, skupiska kryształów lodu, beczki hazmat, szczeliny magmy i gejzery)",
			"Dopasowano kałuże biomowe oraz efekty pogodowe dla wszystkich 8 biomów z zachowaniem płynności mobilnej",
		],
	},
	{
		"version": "v0.8.3-beta",
		"notes": [
			"Czerwony pasek zdrowia wyświetla się teraz nad każdym przeciwnikiem i płynnie maleje wraz z obrażeniami (naprawiono skalowanie billboardu)",
			"Optymalizacja wydajności: odświeżanie HUD ograniczone do 10 Hz oraz brak zbędnych alokacji przy strzelaniu",
			"Optymalizacja kolizji oddziału z zombie (wykorzystanie Z-bucketów i cache pozycji żołnierzy) oraz szybsze czyszczenie list spawnera",
			"Ukrywanie pasków HP dla odległych zombie we mgle aż do podejścia lub otrzymania obrażeń",
		],
	},
	{
		"version": "v0.8.2-beta",
		"notes": [
			"Znacznie ograniczono częstotliwość czerwonych pól zagrożenia pod graczem (globalny cooldown ataków Plujki, dłuższy czas na reakcję i rzadszy spawn Plujek)",
			"Plujki zatrzymują się bliżej oddziału (-12.5m zamiast -18m), dzięki czemu każda broń (w tym Strzelba) może je dosięgnąć",
			"Czerwone pola nie mogą już pokryć wszystkich 3 pasów jednocześnie ani nakładać się na ten sam pas (zawsze zostaje min. 1 bezpieczny pas)",
			"Zbalansowano odstępy między specjalnymi atakami strefowymi Bossów",
		],
	},
	{
		"version": "v0.8.1-beta",
		"notes": [
			"Ulepszona grafika 3D pól na ziemi (strefy przyspieszenia oraz kałuże kwasu, lawy i lodu)",
			"Zamiast bramki z bronią pojawia się teraz obracający się model 3D konkretnej broni do zebrania",
			"Pola na ziemi nie mogą już na siebie nachodzić",
			"Bardziej szczegółowe skiny oddziału (ekwipunek, gogle, szale, pancerz i elementy cybernetyczne)",
		],
	},
	{
		"version": "v0.8.0-beta",
		"notes": [
			"Wydłużono wszystkie poziomy o 1.2x, a od poziomu 3 co 5. poziom (3, 8, 13, 18...) jest 2x dłuższy",
			"Zbalansowano wszystkie bronie względem podstawowego Karabinu i dodano 3 nowe: Granatnik (Lvl 15), Łuk Elektryczny (Lvl 25) i Minigun (Lvl 40)",
			"Dodano 3 nowych przeciwników (Tarczownik, Plujka, Nosiciel) oraz 2 nowych Bossów (Lodowy Golem, Mechaniczny Buldożer)",
			"Dodano zrzuty zaopatrzenia (Airdrop), żetony Specjalistów (Medyk, Saper, Zwiadowca), ruchome bramki, bramki zamiany broni, strefy przyspieszenia i kałuże biomowe",
			"Dodano system Prestiżu (od poziomu 50), Skiny oddziału, Bestiariusz, Wyzwania Dnia oraz tryb Boss Rush (od poziomu 10)",
		],
	},
	{
		"version": "v0.7.5-beta",
		"notes": [
			"Naprawiono krytyczny błąd startu poziomu (brak spawnu i strzelania w wersji Normalnej i Dev, w tym na poziomach 111/112+)",
			"Zastąpiono siatkę przycisków wyboru poziomu wbudowaną klawiaturą numeryczną w grze (z ograniczeniem do odblokowanych poziomów w trybie normalnym oraz do 999999 w trybie Dev)",
			"Nieskończona progresja poziomów z ciągle rosnącą krzywą trudności i gęstszymi falami na wyższych etapach",
		],
	},
	{
		"version": "v0.7.4-beta",
		"notes": [
			"Dodano automatyczne sprawdzanie aktualizacji przy uruchomieniu gry (z publicznego repozytorium GitHub) oraz przycisk ręcznego sprawdzenia w Ustawieniach",
			"Dodano okno aktualizacji z listą zmian i przyciskiem 1-kliknięcia do pobrania i instalacji nowego APK (z zachowaniem zapisu gry)",
			"Włączono uprawnienie INTERNET w konfiguracji Android APK",
		],
	},
	{
		"version": "v0.7.3-beta",
		"notes": [
			"Zmieniono skalowanie obrażeń po przekroczeniu limitu 30 żołnierzy na malejące przyrosty oraz wyświetlanie jako mnożnik z przecinkiem (np. DMG x1,42)",
			"Osłabiono bonusy z bramek modyfikatorów i wprowadzono malejący przyrost z kolejnych trafień pociskami",
			"Pasek postępu na górze poziomu pokazuje teraz procent zabitych lub znikniętych przeciwników zamiast dystansu",
			"Nazwa pobieranego pliku APK zawiera teraz numer wersji",
		],
	},
	{
		"version": "v0.7.2-beta",
		"notes": [
			"Wzbogacono wszystkie biomy o szczegółowe obiekty 3D (kaniony, kaktusy, lodowce, ośnieżone sosny, jeziora kwasu, silosy, rzeki lawy i iglice) oraz lekkie cząsteczki pogody",
			"Po wyjściu z Trybu Dev wszystkie kupione w nim ulepszenia i poziom wracają do stanu sprzed jego włączenia",
			"Naprawiono przeskakiwanie tła po zakupie ulepszeń lub odebraniu nagrody z misji",
		],
	},
	{
		"version": "v0.7.1-beta",
		"notes": [
			"Dodano ukryty Tryb Deweloperski (nielimitowane złoto, wszystkie bronie i swobodny wybór poziomu) z opcją powrotu do wersji normalnej",
		],
	},
	{
		"version": "v0.7.0-beta",
		"notes": [
			"Dodano 4 nowe biomy zmieniające się co 20 poziomów: Pustynna Autostrada (21-40), Arktyczna Zamieć (41-60), Toksyczne Bagna (61-80), Wulkaniczna Otchłań (81-100)",
			"Wydłużono Gorączkę Złota — runda bonusowa i zwykłe poziomy kończą się dopiero po zebraniu lub zniknięciu całego złota",
			"Żetony ulepszeń pojawiają się na wszystkich 3 pasach we wczesnej/środkowej fazie biegu (bez pauzowania gry i bez nakładania na bramki)",
			"Dodano 4-stronicowy samouczek z grafikami dla nowych graczy przy pierwszym uruchomieniu",
			"Dodano ekran Patch Notes w Ustawieniach z historią wszystkich wersji",
		],
	},
	{
		"version": "v0.6.0-beta",
		"notes": [
			"Pojedynki z Bossami na środku autostrady z zatrzymaniem scrollowania i powtarzaną animacją ataku",
			"Wyskakujące ostrzeżenie przed rundą z Bossem (pomijane kliknięciem lub po 4,5s)",
			"3 warianty Bossów (Kolos, Miotacz, Nekromanta), faza szału poniżej 40% HP i czerwone strefy AoE na pasach",
			"Slow-motion przy dobiciu Bossa oraz bonusowa runda Gorączka Złota",
			"Wybuchowe beczki na pasach, pasek Adrenaliny (Gorączka Ognia), paski HP 3D nad Tankami/Barykadami i wybór broni (Karabin / Strzelba / Laser)",
		],
	},
	{
		"version": "v0.5.3-beta",
		"notes": [
			"Ustawienia jakości grafiki (Niska / Średnia / Wysoka) i limitu FPS (30 / 45 / 60 / Bez limitu)",
			"Optymalizacja termiczna CPU/GPU: redukcja cieni, throttling cyklu dnia/nocy i odległych zombie, pooling popupów",
		],
	},
	{
		"version": "v0.5.2-beta",
		"notes": [
			"Stały klucz podpisujący Android APK umożliwiający aktualizację gry w miejscu bez utraty zapisu",
		],
	},
	{
		"version": "v0.5.1-beta",
		"notes": [
			"Wolniejsze, precyzyjniejsze sterowanie oddziałem oraz nieruchome bramki, złoto i przeszkody na drodze",
			"Zombie i Bossowie maszerują bezpośrednio w stronę gracza po swoim pasie",
		],
	},
	{
		"version": "v0.5.0-beta",
		"notes": [
			"Naprawiono działanie pauzy podczas poziomu",
			"Spokojniejsza muzyka tła bez drażniących pisków",
			"Odświeżone modele 3D jednostek, zrujnowane miasto i autostrada oraz graficzne UI 9-patch",
		],
	},
	{
		"version": "v0.4.1-beta",
		"notes": [
			"Nowe modele 3D żołnierzy, gigantów i zombie, limit oddziału do 30 jednostek (start od 1) i widoczna tarcza",
			"Cykl dnia i nocy oraz spójny styl UI Tactical Arcade",
		],
	},
	{
		"version": "v0.4.0-beta",
		"notes": [
			"Automatyczny zapis lokalny między instalacjami i wersjami (user:// + Documents/GameForDunia + schowek)",
			"Animacja śmierci Bossa przed ekranem Zwycięstwa / Porażki",
		],
	},
	{
		"version": "v0.3.0-beta",
		"notes": [
			"Niska kamera nad jezdnią, mgła liniowa ukrywająca horyzont i 5 proceduralnych tekstur budynków",
		],
	},
	{
		"version": "v0.2.0-beta",
		"notes": [
			"Krótszy zasięg strzału + ulepszenie zasięgu, losowe pasy dla wrogów i bramek, rekrutowani Giganci w oddziale",
			"Koniec poziomu dopiero po pokonaniu wszystkich wrogów, brak złota w Endless i droższe ulepszenia",
		],
	},
	{
		"version": "v0.1.0-beta",
		"notes": [
			"Pierwsze wydanie grywalne APK: 3-pasowa autostrada, hordy zombie, Bossowie co 5 poziomów, 3 typy Gigantów, Power-Upy, Misje, tryb Endless, audio BGM/SFX i strona Credits",
		],
	},
]


static func get_formatted_text() -> String:
	var lines: PackedStringArray = []
	for entry in ENTRIES:
		lines.append("=== %s ===" % str(entry.get("version", "")))
		var notes: Array = entry.get("notes", [])
		for n in notes:
			lines.append("• %s" % str(n))
		lines.append("")
	return "\n".join(lines).strip_edges()
