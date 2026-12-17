# Game for Dunia

Mobilna gra akcji 3D w widoku pionowym **Portrait 9:16** (Godot 4 + GDScript, cel: Android). Akcja toczy się na trzypasmowej autostradzie zawieszonej nad miastem:

- **Lewy pas (Wsparcie):** cokoły z gigantami (aktywacja ogniem/złotem, ogień krzyżowy).
- **Środkowy pas (Zasoby / Przeszkody):** bramki modyfikatorów, złoto, barykady.
- **Prawy pas (Horda):** główne fale zombie.

Pełny opis projektu i plan 7 etapów znajduje się w [`docs/GAME_DESIGN_PLAN.md`](docs/GAME_DESIGN_PLAN.md).

---

## Status realizacji

- [x] **Etap 1:** Konfiguracja środowiska i repozytorium (Godot 4 Mobile Renderer, Portrait 9:16, `.gitignore`, struktura katalogów, przewodnik eksportu Android).
- [x] **Etap 2:** Prototyp 3-pasmowej autostrady (Infinite Treadmill) i sterowania oddziałem (One-Thumb Control + formacja startowa 6 żołnierzy 2×3).
- [x] **Etap 3:** Strzelanie, Object Pooling i horda zombie (4 typy zombie ze sprite'ami, auto-strzelanie, kolizje XZ, Game Over / Restart).
- [ ] **Etap 4:** Mechanika 3 pasów — bramki, zasoby i gigant na cokole.
- [ ] **Etap 5:** UI, progresja i system poziomów.
- [ ] **Etap 6:** Oprawa wizualna, Game Feel i dźwięk.
- [ ] **Etap 7:** Testy na Androidzie i optymalizacja.

---

## Jak uruchomić prototyp (Godot 4.3+)

1. Zainstaluj **Godot 4.3+** (Standard / GDScript).
2. Wybierz **Import** i wskaż plik `project.godot` w tym repozytorium.
3. Uruchom główną scenę (`F5` / przycisk Play — `res://scenes/main.tscn`).

### Sterowanie w prototypie (Etap 2)
- **Android (dotyk):** przeciągaj palcem w lewo/prawo po ekranie (One-Thumb Control).
- **PC (mysz):** przytrzymaj lewy przycisk myszy i przeciągaj w lewo/prawo.
- **PC (klawiatura):** `A` / `D` lub strzałki `←` / `→`.
- **Testowanie formacji:** przyciski `-1`, `+1`, `+5`, `Reset (6)` na dole ekranu lub klawisze `Q` / `E` (`↓` / `↑`).

## Eksport na Androida (.apk)

Szczegółowa instrukcja konfiguracji JDK 17, Android SDK i Export Templates w Godot 4 znajduje się w [`docs/ANDROID_SETUP.md`](docs/ANDROID_SETUP.md).

## Struktura projektu

```text
├── project.godot
├── icon.svg
├── docs/
│   ├── GAME_DESIGN_PLAN.md
│   └── ANDROID_SETUP.md
├── scenes/
│   ├── main.tscn
│   ├── environment/highway_segment.tscn
│   └── player/
│       ├── squad.tscn
│       └── soldier.tscn
├── scripts/
│   ├── core/
│   │   ├── highway_config.gd
│   │   └── game_manager.gd
│   ├── environment/
│   │   ├── highway_segment.gd
│   │   └── infinite_highway.gd
│   ├── player/
│   │   ├── soldier_unit.gd
│   │   ├── squad_formation.gd
│   │   └── squad_controller.gd
│   └── enemies/
└── prefabs/
```