# Game for Dunia — Plan projektu i mechanika 3 pasów

## 1. Mechanika 3 pasów na autostradzie (Portrait 9:16)

Akcja gry rozgrywa się na szerokiej, trzypasmowej autostradzie zawieszonej nad miastem (widok pionowy 9:16).

### Podział ról na pasach
- **Lewy pas (Strefa taktyczna i wsparcia):** Cokoły z gigantami (komandos z minigunem, grenadier, laser), które gracz aktywuje ogniem lub złotem, aby prowadziły ogień boczny na pozostałe pasy.
- **Środkowy pas (Strefa przejściowa / zasobów / przeszkód):**
  - Bramki modyfikatorów (`+X`, `x2`, `+szybkostrzelność`, czerwone bramki do zbicia na plus),
  - Złote bryłki i skrzynie z zaopatrzeniem,
  - Niszczalne barykady / wraki aut.
- **Prawy pas (Główna strefa zagrożenia):** Gęste fale zombie, w późniejszych falach / przy bossach rozlewające się także na pas środkowy.

### Sterowanie i kamera
- **One-Thumb Control:** Płynne przesuwanie palcem po osi X (również *pomiędzy* pasami).
- **Kamera:** Pionowe 9:16 z zachowaniem stałej szerokości kadru (`KEEP_WIDTH`), aby wszystkie 3 pasy i barierki były zawsze czytelne na każdym telefonie.

---

## 2. Plan realizacji (7 etapów)

- [x] **Etap 1:** Konfiguracja środowiska i repozytorium (`.gitignore`, struktura katalogów, projekt Godot 4 Portrait 9:16, instrukcja eksportu na Androida).
- [x] **Etap 2:** Prototyp autostrady i sterowania (Infinite Treadmill 3-pasmowy, płynny ruch oddziału dotyk/mysz/klawiatura, formacja startowa 6 żołnierzy 2×3).
- [x] **Etap 3:** Strzelanie, Object Pooling i horda zombie.
- [ ] **Etap 4:** Mechanika 3 pasów — bramki, zasoby i gigant na cokole.
- [ ] **Etap 5:** UI, progresja i system poziomów.
- [ ] **Etap 6:** Oprawa wizualna, Game Feel i dźwięk.
- [ ] **Etap 7:** Testy na Androidzie i optymalizacja.
