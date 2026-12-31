# Azure Peak — Dao of Nine Heavens

A local, offline-first **Xianxia RPG / Cultivation Simulator** built with Flutter (Dart 3.14 / Flutter 3.50) for **Linux desktop** and **Android phones** (tuned for the **Samsung Galaxy A17**, 6.7" 1080×2340 FHD+ Super AMOLED portrait display).

Not browser-based: compiles to a native desktop executable and a native Android APK with dependency-free atomic JSON save/load.

## Features

- **Cultivation Realms & Breakthrough Risk**: 6 major realms × 4 minor stages (24 stages total, from *Qi Condensation* to *Tribulation Transcendence*). Every breakthrough shows a transparent breakdown of base chance, meridian harmony, Dao Heart composure, catalyst pill bonus, toxicity penalty, injury recoil, and cracked-meridian risk. Failed major breakthroughs inflict lightning backlash (qi loss, injury days, and vessel cracking).
- **Qi & Eight Extraordinary Meridians**: Interactive body-circuit diagram (`CustomPainter`) for the Ren, Du, Chong, Dai, Yinwei, Yangwei, Yinqiao, and Yangqiao vessels. Open sealed vessels, circulate qi to raise flow level (0–5) and purity, harmonize paired vessels for +25% bonus resonance, and purge toxicity.
- **Spirit-Herb Refining & Alchemy**: 9 spirit herbs, 10 pills/elixirs, and 10 recipes across tiers 1–5. Features flame control (*Gentle*, *Balanced*, *Fierce*), Five-Element catalyst synergy, live success/Supreme/backlash odds preview, pill grading (*Impure* → *Supreme*), and cauldron backlash risk.
- **Turn-Based Tactical Combat**: 5 expedition regions, 15+ enemies + 5 region bosses, enemy intent telegraphs (*Strike*, *Heavy Strike*, *Gathering Qi*, *Guard*, *Hex*, *Qi Siphon*), 4 combat stances, Five-Element (*Wu Xing*) matchup multipliers, status effects (*Burn*, *Bleed*, *Vulnerable*, *Qi Block*, *Jade Ward*, *Rejuvenate*, *Qi Surge*), charge-interrupt techniques, quick pills, and retreat checks.
- **Random Encounters & Market**: Wandering daoists, spirit springs, mossy sword steles, injured spirit beasts, peddlers, technique manuals, and a Spirit Stone market.
- **Combat & Event Log**: Structured, date-stamped, category-filterable chronicle pinned as a right sidebar on desktop (`>= 960px`) and accessible via one tap on mobile.
- **Local Save / Load**: 3 manual Jade Slip slots + Autosave using atomic `.tmp`-then-rename JSON writes, plus clipboard JSON Export/Import to transfer saves between desktop and your Samsung A17.

## Module Layout (`lib/`)

- `lib/models/` — Pure serializable models (`realm.dart`, `meridian.dart`, `item.dart`, `technique.dart`, `combat.dart`, `log_entry.dart`, `game_state.dart`).
- `lib/data/` — Static catalogs (`realms_data.dart`, `meridians_data.dart`, `herbs_and_pills_data.dart`, `techniques_data.dart`, `locations_and_enemies_data.dart`).
- `lib/systems/` — Pure game logic modules (`cultivation_system.dart`, `meridian_system.dart`, `alchemy_system.dart`, `combat_system.dart`, `world_system.dart`, `inventory_utils.dart`, `game_engine.dart`).
- `lib/services/` — `storage_service.dart` (Linux `$XDG_DATA_HOME/azure_peak_cultivation/saves` / `$HOME/.local/share/azure_peak_cultivation/saves` and Android `filesDir/saves` via `com.azurepeak.cultivation/storage` `MethodChannel`).
- `lib/theme/` — `app_theme.dart` (ink-wash jade/gold Material 3 dark theme).
- `lib/ui/widgets/` — Reusable widgets (`stat_bar.dart`, `hud_header.dart`, `log_panel.dart`, `meridian_canvas.dart`, `breakthrough_dialog.dart`, `combat_arena.dart`, `alchemy_panel.dart`, `save_load_sheet.dart`).
- `lib/ui/screens/` — Responsive screens (`title_screen.dart`, `game_shell.dart`, `cultivate_view.dart`, `meridians_view.dart`, `explore_view.dart`, `character_view.dart`).

## Running on Linux Desktop

The prebuilt release binary is located at:

```bash
./build/linux/x64/release/bundle/azure_peak
```

To rebuild or run in development:

```bash
flutter analyze
flutter test
flutter build linux --release
```

## Building & Installing on Samsung Galaxy A17 (Android)

Both Galaxy A17 4G (Helio G99) and 5G (Exynos 1330) are `arm64-v8a` Android devices with a 6.7" 1080×2340 display. On a machine with internet access to `services.gradle.org` / Google Maven:

```bash
# Build a compact arm64-v8a release APK (or omit --target-platform for universal)
flutter build apk --release --target-platform android-arm64

# Install onto a connected Samsung Galaxy A17 via USB debugging
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Alternatively, copy `build/app/outputs/flutter-apk/app-release.apk` to the phone and open it to sideload (allowing installs from your file manager).

### Note on Signing
Release builds in `android/app/build.gradle.kts` currently use debug signing keys for convenient local sideloading onto your personal phone. Configure a proper keystore before distributing publicly.
