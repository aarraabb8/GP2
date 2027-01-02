# Maestro (Android)

- `guest_smoke.yaml`: opens the app and walks the five tabs as a guest.
- `tourist_booking.yaml`: signs in, books a seat, closes the app and opens it again. It gets the email and the password from the command line.

`node qa/automated-tests/tests/android.js` runs both, checks the database and the phone without internet, and writes the results. It needs one phone or emulator in `adb devices` and an APK made for the local server copy:

```
flutter build apk --release --target-platform android-x64 --dart-define=JORDANSIDE_SUPABASE_URL=http://10.0.2.2:54361 --dart-define=JORDANSIDE_SUPABASE_KEY=lab
```

An APK built only for real phones (`android-arm64`) does not open on an x86 emulator.
