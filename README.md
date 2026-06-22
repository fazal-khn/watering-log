# Watering Log

[![Flutter](https://img.shields.io/badge/Flutter-3.11-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Provider](https://img.shields.io/badge/Provider-State-brightgreen)](https://pub.dev/packages/provider)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20iOS-lightgrey)](https://flutter.dev/)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

A clean, beautiful, and intuitive plant care companion app built with Flutter. Designed for plant lovers, it tracks individual watering cycles, evaluates plant health metrics, displays progress stats, and handles data persistently fully offline.

---

## 🌿 Features

- **Plant Profiles**: Register plants with customized names, species, photo representations, and tailored watering interval cycles (in days).
- **Watering Log Tracker**: Record watering events with a single tap. The app automatically calculates the next scheduled watering date.
- **Health Indicators**: Dynamic progress charts and status gauges indicating if a plant is "Healthy", "Thirsty", or "Overwatered" based on historical logs.
- **Offline Persistence**: Fully offline operation with data serialization. Plant datasets and settings are cached locally using `shared_preferences`.
- **Dynamic Themes**: Toggle between clean light mode (ideal for outdoors) and a dark botanical mode powered by `provider` state management.
- **Statistics Dashboards**: Insightful cards displaying overall collection health, pending actions, and achievements.

---

## 🛠️ Tech Stack & Packages

- **State Management**: `provider` (decouples business logic from views)
- **Data Persistence**: `shared_preferences` (JSON string parsing for offline caching)
- **Utilities**:
  - `uuid` (unique keys for plant records)
  - `intl` (date format localization)
  - `google_fonts` (modern Outfit and Inter typography)
- **Core Widgets**:
  - `stats_card.dart` (health progress logs)
  - `watering_button.dart` (interactive custom check-ins)
  - `health_indicator.dart` (dynamic circular loaders)

---

## 📂 Codebase structure

```
lib/
├── main.dart
├── models/
│   └── plant.dart             # Plant model (JSON serialization maps)
├── providers/
│   ├── plant_provider.dart    # Shared preferences data load/save state
│   └── theme_provider.dart    # Global style theme control
├── screens/
│   ├── home_screen.dart       # Plant collection grid & statistics
│   ├── add_plant_screen.dart  # Form field for registering plants
│   └── plant_detail_screen.dart# Historical log list & health stats
├── theme/
│   └── app_theme.dart         # Botanical design theme colors
└── widgets/
    ├── plant_card.dart        # Grid card with countdown indicators
    └── health_indicator.dart  # Dynamic status widget
```

---

## 🚀 Setup & Execution

1. **Prerequisites**: Make sure Flutter SDK (v3.11+) is installed.

2. **Clone the Repository**:
   ```bash
   git clone https://github.com/fazal-khn/watering-log.git
   cd watering-log
   ```

3. **Install Packages**:
   ```bash
   flutter pub get
   ```

4. **Run Dev Environment**:
   ```bash
   flutter run
   ```

---

## 📄 License

Distributed under the MIT License. See `LICENSE` for details.
