<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/icon/wordmark_dark.png">
  <img src="assets/icon/wordmark.png" alt="ዛሬ Zare" width="420">
</picture>

The Ethiopian calendar for your home screen. Free, open source, no ads, no tracking, works offline.

**[Website](https://zareapp.pages.dev)** · [Privacy policy](https://zareapp.pages.dev/privacy) · [Terms of service](https://zareapp.pages.dev/terms)

The website has live widgets, a year view and a date converter you can use in your browser. The app is coming soon to Google Play.

*Zare* (ዛሬ) means today. The logo is an adey flower rising over the highlands like the sun, because the Ethiopian day begins at sunrise. Its thirteen petals are the thirteen months.

![Zare screens](docs/screens.png)

## Widgets

26 home screen widgets, all resizable. Each one can be restyled in the app's widget studio: seven styles, background opacity and Ge'ez numerals.

- **New:** today, full month, Ethiopian clock, next holiday, the year in dots, Ethiopian and Gregorian side by side, fasting, agenda, event countdown, Ge'ez date
- **Classics:** the original date, day and progress widgets in light, dark and both glass styles

![Zare widgets](docs/widgets.png)

## The app

- **Today:** date, Ethiopian time, fasts, saint of the day, what is coming up, how much of the year has passed
- **Calendar:** month view with Gregorian days, and the year as a flower
- **Events:** repeat on the Ethiopian calendar, with reminders and countdown widgets
- **Holidays:** national, Orthodox, Islamic and cultural days for any year. Choose which to see
- **Converter:** Ethiopian, Gregorian and Hijri
- **Bahire Hasab:** Fasika and the fasts worked out step by step
- **Icon:** changes from sunrise to midday to evening. You can turn this off in Settings
- **Also:** greeting cards, exact age, days between dates, a Ge'ez number converter and today's date in the status bar
- **Languages:** አማርኛ, Afaan Oromoo, ትግርኛ, English

## Build it

You need Flutter 3.47 or later and JDK 17.

```
flutter pub get
flutter run
```

Widgets, reminders and the status bar date are Android only.

## How it fits together

| Path | What it is |
| --- | --- |
| `assets/data/calendar.json` | Names, holidays, colours and patterns. Shared by Dart and Kotlin |
| `lib/core/calendar/` | Calendar arithmetic, Bahire Hasab, Hijri, holidays |
| `lib/screens/`, `lib/tools/` | The app |
| `android/.../calendar/` | The same calendar rules in Kotlin |
| `android/.../widget/` | Draws every widget, in the app, on the home screen and in the picker |
| `android/.../reminder/` | Reminders and the status bar date |
| `android/.../AppIcon.kt` | Switches the launcher icon through the day |
| `website/` | [zareapp.pages.dev](https://zareapp.pages.dev). [How to deploy it](website/README.md) |
| `brand/` | [Brand kit](brand/README.md) and Google Play images and texts |

Widgets work out the date themselves, so they stay right even if the app is never opened.

Some files are generated. Edit the script, not the output:

| Script | Makes |
| --- | --- |
| `node tool/build_calendar_data.mjs` | `calendar.json` |
| `node tool/build_widget_resources.mjs` | Widget XML, labels and manifest entries |
| `node tool/build_icons.mjs` | Logo and launcher icons |
| `node tool/build_brand.mjs` | [Brand kit](brand/README.md) and store images |
| `tool/export_previews.sh <device>` | Widget picker images, drawn by a debug build |

## Tests

```
flutter test
cd android && ./gradlew :app:testDebugUnitTest
```

The Dart tests check dates against ICU and Fasika against the Julian computus. The Kotlin tests check that the widgets agree with the app.

## Publishing

See [docs/PUBLISHING.md](docs/PUBLISHING.md).

## Contributing

Corrections to the Afaan Oromoo and Tigrinya text are especially welcome. App text is in `lib/app/strings.dart` and calendar text is in `tool/build_calendar_data.mjs`.

Islamic dates use the Umm al-Qura calendar and can differ from the local moon sighting by a day. You can adjust this in settings.

## License

MIT. Fonts are Roboto Flex, Noto Sans Ethiopic and Noto Serif Ethiopic, under the [SIL Open Font License](https://openfontlicense.org).
