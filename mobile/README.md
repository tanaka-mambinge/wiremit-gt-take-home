# Wiremit app

A small Android app for the transfers service. You can send money, cancel a pending transfer and look
through your saved people. There's no sign-in, so it starts by asking which sample customer you are.

## Running it

You'll need [Flutter](https://docs.flutter.dev/get-started/install), an Android emulator and the service
running.

```bash
flutter run
```

By default the app talks to `http://10.0.2.2:8000`, which is how the emulator reaches your computer. If your
service is somewhere else, add `--dart-define=API_URL=http://10.0.2.2:8001` with your own address. Release
builds only allow `https`.

## Tests

```bash
flutter analyze
```

```bash
flutter test
```
