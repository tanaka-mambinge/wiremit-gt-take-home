# Wiremit app

Android app for the transfers service: send money, cancel a pending transfer and browse saved people.
There is no sign-in, so the app first asks which sample customer is using it.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install), an Android emulator and the service running.

```bash
flutter run
```

The app looks for the service at `http://10.0.2.2:8000`, which is your computer as seen from the emulator.
To use another address, add `--dart-define=API_URL=http://10.0.2.2:8001`. Release builds only allow `https`.

## Check it

```bash
flutter analyze
```

```bash
flutter test
```
