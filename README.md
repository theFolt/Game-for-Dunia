# Game for Dunia

**Game for Dunia** is a vertical **9:16 3D arcade zombie-shooter runner** built in **Godot 4** (GDScript) for **Android** and desktop. You command a growing squad sprinting down an elevated 3-lane night-city highway surrounded by glowing skyscrapers, fighting off waves of 3D zombies and Boss Mutants.

---

## Core Gameplay & Features

### 3-Lane Mixed Tactical Highway
- **One-Thumb Control:** Drag smoothly across all 3 lanes (and *between* lanes) with touch, mouse, or `A`/`D` / arrow keys.
- **Mixed Dynamic Spawns:** Enemies, modifier gates, recruitable Big Soldier pedestals, barricades, supply crates, and gold ore appear across all 3 lanes so every run stays unpredictable.
- **Modifier Gates:**
  - `+X` / `x2` / `+20% Fire Rate` gates scale up your squad.
  - **Red negative gates (`-X`)** can be shot mid-run to flip them positive (`+1` per hit).
- **Squad Cap & Overflow Power:** Start each run with **1 soldier** (expandable via upgrades) up to **30 active 3D soldiers** in formation; any extra units gained past 30 automatically convert into **+4% Squad DMG** per unit.

### 3D Units & Special Archetypes
- **Player Soldiers & Big Soldiers:** 3D stylized soldiers plus recruitable **Giant Commandos** (**Minigun**, **Grenadier**, and **Laser**) that join your squad and fire straight ahead alongside your troops.
- **5 Zombie Types:** **Basic**, **Runner**, **Exploder** (AoE chain-reaction detonation), **Tank**, and towering **Boss Mutants** every 5th level with a dramatic collapse animation before the Victory screen.
- **Power-Up Supply Crates:** Collect **Triple Shot**, **Piercing Rounds**, and **Shield** (displays a glowing protective bubble around every unit in your squad).

### Progression, Modes & Audio
- **Infinite Auto-Generated Levels:** Deterministic per-level seeds with a gentle, steady difficulty ramp; stages complete only after clearing all remaining enemies.
- **Unlockable Endless Mode:** Unlocks after clearing Level 5 (pure high-score survival without gold farming).
- **4 Permanent Upgrades & Rotating Missions:** Upgrade **Starting Squad**, **Base Damage**, **Shooting Range**, and **Gold Value** using gold earned from levels and 3 rotating bounties.
- **Persistent Auto-Save:** Automatically saves atomically to `user://` and mirrors to `Documents/GameForDunia/save_data.json`, with 1-tap **Copy/Restore Save Code** in Settings.
- **Audio & Mobile Polish:** Looping synthwave BGM, 14 procedural SFX with pitch variation, trauma-based camera shake, Android haptics, Safe Area notch support, Pause menu, Settings, and Credits.

---

## Running & Exporting (Godot 4.3+)

1. Open [`project.godot`](project.godot) in **Godot 4.3+** and press **Play (`F5`)**.
2. For Android `.apk` builds, use the included GitHub Actions workflow ([`.github/workflows/android-release.yml`](.github/workflows/android-release.yml)) or copy [`export_presets.cfg.template`](export_presets.cfg.template) to `export_presets.cfg` and follow [`docs/ANDROID_SETUP.md`](docs/ANDROID_SETUP.md).