# WeartherFit

**Wear what the weather wants.**

WeartherFit is an Android app (built with Flutter) that suggests outfits from the clothes you already own, based on the real *feels-like* temperature, where you're going (outdoors, commuting, or an air-conditioned room), your skin tone and undertone, and what you find comfortable.

> 🚧 **Status: Phase 1 – design + first working build (work in progress).**
> The UI, onboarding, live weather, and a simple outfit picker work. The local database, the full recommendation engine, and the on-device AI model are next.

---

## Why

Most outfit apps only look at temperature. In a tropical place like the Philippines, 32 °C with 80 % humidity feels very different from a dry 32 °C, and many of us go from a hot street into a freezing classroom or mall. WeartherFit uses the feels-like temperature and your setting, and learns what *you* find comfortable.

## Features (Phase 1)

- **Onboarding:** skin tone (Monk Skin Tone scale), undertone (with a 2-question quick test), comfort traits, home city search, optional morning notice
- **Today:** live weather (feels-like, humidity, rain, UV), setting toggle (Outdoors / Commute / Air-con), outfit pick with "why" chips, 👍 "Wear this" / 👎 feedback with reasons
- **Smart states:** offline mode (shows saved weather), not enough items, out of suggestions
- **Closet:** grid by tops / bottoms / layers, color filter, item details, "never suggest"
- **Add item:** capture → confirm colors → tag type, fabric and fit
- **Profile:** edit style settings, morning notice switch, reset all data
- **Privacy first:** no login, everything stays on the phone

## Design

Designed in Figma first: a small design system (color variables, type scale, spacing, components) and 24 screens covering the main flows and edge states. Exported screens are in [`/design`](design).

- Font: Plus Jakarta Sans
- The UI is intentionally neutral (warm off-white + one teal accent) so the **clothing colors** are the only vivid colors on screen.

## Tech

| Part | Choice |
|---|---|
| App | Flutter (Dart), Android-first |
| Weather | [Open-Meteo](https://open-meteo.com) (free, no API key) + its geocoding API for city search |
| Storage | On-device only (shared_preferences now, SQLite/Drift next) |
| Morning notice | workmanager + flutter_local_notifications |
| Fonts / icons | google_fonts, flutter_svg |

## Project structure

```
lib/
  data/        sample closet, skin tones
  logic/       outfit picker (placeholder for the full engine)
  models/      clothing item, feedback
  screens/     onboarding, today, closet, add_item, profile
  services/    weather_service, daily_notice
  state/       app state
  theme/       colors, text, spacing, theme (from the Figma values)
  widgets/     shared components
design/        Figma exports
test/          unit tests (weather + outfit logic)
```

## Run it

```bash
flutter pub get
flutter run -d chrome     # quick preview in the browser
flutter test              # unit tests
```

The morning notice only works on Android (not in the browser).

## Roadmap

- [x] Phase 1: Figma design system + screens
- [x] Live weather + offline cache + morning notice
- [x] Flutter UI for all main flows
- [ ] Save the closet on the phone (Drift / SQLite)
- [ ] Full recommendation engine (color harmony, skin-tone fit, learning from feedback)
- [ ] On-device clothing-type classifier (MobileNetV3, trained in Google Colab, TensorFlow Lite)
- [ ] Real camera + background removal (ML Kit) + color extraction (k-means)
- [ ] User testing + case study

## Credits

Weather data by [Open-Meteo.com](https://open-meteo.com) (CC BY 4.0).
