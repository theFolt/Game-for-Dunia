# Game for Dunia

Mobilna gra akcji 2.5D/3D w widoku pionowym **Portrait 9:16** (Godot 4 + GDScript, cel: Android). Akcja toczy się na trzypasmowej autostradzie zawieszonej nad miastem:

- **Lewy pas (Strefa wsparcia):** cokoły z **Gigantem z minigunem** — ostrzelaj cokół lub użyj złota, aby aktywować niszczycielski ogień krzyżowy przez środkowy i prawy pas.
- **Środkowy pas (Strefa zasobów i przeszkód):** bramki modyfikatorów (`+X`, `x2`, `+20% ogień`, oraz czerwone bramki `-X`, które po ostrzelaniu zamieniają się na plus!), bryłki złota z magnetycznym zbieraniem i niszczalne barykady.
- **Prawy pas (Główna strefa zagrożenia):** eskalujące fale 4 typów zombie (**Basic**, **Runner**, **Tank**, **Exploder**), rozlewające się na pas środkowy w wyższych falach.

Pełny opis projektu i plan 7 etapów: [`docs/GAME_DESIGN_PLAN.md`](docs/GAME_DESIGN_PLAN.md).

---

## Status realizacji — wszystkie 7 etapów ukończone

- [x] **Etap 1:** Konfiguracja środowiska i repozytorium (Godot 4 Mobile Renderer, Portrait 9:16, `.gitignore`, struktura katalogów, przewodnik eksportu Android).
- [x] **Etap 2:** Prototyp 3-pasmowej autostrady (*Infinite Treadmill*) i sterowania oddziałem (*One-Thumb Control* + dynamiczna formacja startowa 2×3).
- [x] **Etap 3:** Auto-strzelanie, zero-alokacyjny `ObjectPool` (pociski + 4 typy zombie), kolizje XZ i Game Over.
- [x] **Etap 4:** Pełna mechanika 3 pasów — Gigant na cokole z ogniem krzyżowym, ostrzeliwane bramki modyfikatorów, bryłki złota i niszczalne barykady.
- [x] **Etap 5:** Menu główne z wyborem etapów (8 poziomów + tryb **Endless**), zapis postępu (`user://save_data.json`), 3 stałe ulepszenia, HUD z paskiem postępu oraz ekrany Zwycięstwo / Porażka.
- [x] **Etap 6:** Oprawa wizualna 2.5D ze sprite'ami wszystkich postaci i rekwizytów, latarnie autostradowe, pływający licznik oddziału, wstrząsy kamery (*camera shake*), hit-flash + knockback oraz 11 efektów dźwiękowych WAV z losowym pitchem.
- [x] **Etap 7:** Optymalizacja pod Androida (Mobile renderer, ETC2/ASTC, 1024 shadow map, ekran ładowania 9:16, szablon [`export_presets.cfg.template`](export_presets.cfg.template)).

---

## Jak uruchomić i wyeksportować na Androida

1. Otwórz [`project.godot`](project.godot) w **Godot 4.3+** i naciśnij **Play (`F5`)**.
2. Aby wyeksportować `.apk` / `.aab`, skopiuj `export_presets.cfg.template` do `export_presets.cfg` i postępuj zgodnie z [`docs/ANDROID_SETUP.md`](docs/ANDROID_SETUP.md).

### Sterowanie
- **Android (dotyk):** przeciągaj kciukiem w lewo/prawo (*One-Thumb Control*).
- **PC (mysz / klawiatura):** przeciąganie LPM albo `A` / `D` / strzałki `←` / `→`.
- **Strzelanie:** automatyczne (celuj w hordę, czerwone bramki, barykady oraz cokół Giganta na lewym pasie!).