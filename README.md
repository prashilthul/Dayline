# dayline

One quote when the day needs one. It arrives, you can keep it, and it comes
back at random hours you choose.

<p align="center">
  <img src="docs/screenshots/7-widget.png" width="320" alt="the home-screen widget">
</p>

<p align="center">
  <img src="docs/screenshots/1-onboarding-quote.png" width="200" alt="onboarding">
  <img src="docs/screenshots/4-today.png" width="200" alt="a quote">
  <img src="docs/screenshots/5-today-light.png" width="200" alt="the same quote in light mode">
  <img src="docs/screenshots/6-saved.png" width="200" alt="saved quotes">
</p>

- Swipe the quote away for the next one; double-tap to keep it.
- Reminders at random times inside a window you set, with the quote as the reminder.
- A 5×2 home-screen widget with the same quote. An arrow turns to the next
  quote without opening the app, and a tap anywhere else opens it to read.
- Light and dark, JetBrains Mono, no account, no server. The API key is
  encrypted on the device and never leaves it.

## Run it

```sh
flutter pub get
flutter run
```

It reads quotes from [API Ninjas](https://api-ninjas.com) with your own free
key, pasted on the onboarding screen. Without a key it reads from its bundled
set, offline.

## Build

```sh
flutter build apk --release
```

## Screenshots

Rendered from the app itself:

```sh
flutter test tool/screenshots_test.dart --update-goldens
```

The icon is drawn by `python3 tool/make_icon.py` and written to every platform.

## Tests

```sh
flutter test
```
