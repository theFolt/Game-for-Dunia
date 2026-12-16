# Konfiguracja eksportu na Androida (Godot 4)

Ten przewodnik pozwala wygenerować pierwszy testowy plik `.apk` z projektu **Game for Dunia** na telefon z Androidem.

## 1. Wymagane narzędzia (jednorazowo na komputerze)
1. **Godot 4.3+** (Standard Edition — GDScript, nie wymaga .NET).
2. **OpenJDK 17** (np. Eclipse Temurin 17) — wymagany przez Android Gradle/SDK.
3. **Android Studio** (lub samo Android SDK Command-Line Tools) z zainstalowanymi pakietami:
   - Android SDK Platform-Tools
   - Android SDK Build-Tools (najnowsze)
   - Android SDK Platform (API 34 lub nowsze)
   - NDK (Side by side) — opcjonalnie, jeśli będziesz używać Gradle Build.

## 2. Konfiguracja w Godot Editor
1. Otwórz projekt (`project.godot`) w Godot 4.
2. Wejdź w **Editor → Manage Export Templates…** i kliknij **Download and Install** dla swojej wersji Godota.
3. Wejdź w **Editor → Editor Settings → Export → Android**:
   - **Java SDK Path:** wskaż katalog OpenJDK 17.
   - **Android SDK Path:** wskaż katalog Android SDK (np. `~/Android/Sdk` lub `%LOCALAPPDATA%\Android\Sdk`).
   - **Debug Keystore:** Godot może użyć domyślnego debug keystore (`~/.android/debug.keystore`) lub możesz wygenerować własny poleceniem:
     ```bash
     keytool -keyalg RSA -genkeypair -alias androiddebugkey -keypass android -keystore debug.keystore -storepass android -dname "CN=Android Debug,O=Android,C=US" -validity 9999 -deststoretype pkcs12
     ```

## 3. Dodanie presetu eksportu Android
1. Wejdź w **Project → Export… → Add… → Android**.
2. Ustaw podstawowe opcje:
   - **Package → Unique Name:** `com.thefolt.gamefordunia`
   - **Package → Name:** `Game for Dunia`
   - **Architectures:** zaznacz `arm64-v8a` (standard nowoczesnych telefonów Android; do emulatorów x86 można dodać `x86_64`).
   - **Screen → Orientation:** `Portrait` (zgodne z `project.godot`).
3. Kliknij **Export Project…**, zapisz plik w folderze `builds/game-for-dunia-debug.apk` (folder `builds/` jest ignorowany w `.gitignore`).

> **Uwaga bezpieczeństwa:** Plik `export_presets.cfg` jest celowo wpisany do `.gitignore`, aby nie wypychać przypadkiem ścieżek lokalnych ani haseł do keystore na GitHuba.
