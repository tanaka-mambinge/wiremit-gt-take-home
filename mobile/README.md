# Wiremit app

A small Android app for the transfers service. You can send money, cancel a pending transfer and look
through your saved people. There's no sign-in, so it starts by asking which sample customer you are.

## What you'll need

- [Flutter](https://docs.flutter.dev/get-started/install) 3.44 or newer (I used 3.44.2)
- The Android SDK, which comes with [Android Studio](https://developer.android.com/studio)
- JDK 17 or newer (I used 21)
- An Android emulator, or an Android phone with USB debugging turned on

`flutter doctor` will tell you if anything is missing.

## Settings

There's only one, the address of the service. The app doesn't read a `.env` file or hold any keys; you pass
the address in when you run or build it.

| Setting | What it's for | If you leave it out |
| --- | --- | --- |
| `API_URL` | Where the service is | `http://10.0.2.2:8000`, which is your computer as seen from an emulator |

## Running it

First start the service, from the top folder of the project (see [Getting it running](../README.md#getting-it-running)):

```bash
docker compose up --build
```

Then, from this `mobile/` folder, get the packages:

```bash
flutter pub get
```

### On an emulator

See which emulators you have, then start one:

```bash
flutter emulators
```

```bash
flutter emulators --launch <emulator id>
```

Run the app:

```bash
flutter run
```

If you changed `API_PORT` in `.env`, tell the app the new port:

```bash
flutter run --dart-define=API_URL=http://10.0.2.2:8001
```

### On your own phone

Plug it in. This lets the phone reach the service on your computer through the cable (`adb` is in the
Android SDK's `platform-tools` folder):

```bash
adb reverse tcp:8000 tcp:8000
```

```bash
flutter run --dart-define=API_URL=http://127.0.0.1:8000
```

If you have an emulator running too, `flutter devices` lists both and `-d <device id>` picks one.

## Building a release

A release build only talks to `https` addresses, so you'll need the service hosted somewhere:

```bash
flutter build apk --release --dart-define=API_URL=https://your-service.example.com
```

```bash
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

It's signed with the debug key, which is fine for trying it out but not for the Play Store.

## Tests

```bash
flutter analyze
```

```bash
flutter test
```
