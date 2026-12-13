# Where Money

Where Money is a personal finance app built with Flutter and Dart. Track
transactions, budgets, wallets, assets, savings goals, debts, and recurring
payments. Data is kept on-device and can be synced to a private Firestore
account.

## Requirements

- Flutter SDK (Dart 3.13 or newer)
- Android Studio or Xcode for the corresponding mobile platform
- Firebase CLI and FlutterFire CLI for Firebase setup

## Run locally

```sh
flutter pub get
flutter run
```

The app also includes Flutter project scaffolding for web, Windows, macOS, and
Linux. Firebase Google sign-in and AI voice interpretation currently target
Android and Apple devices.

## Firebase setup

The Android Firebase app is configured for this project. Finance data stays
local until Google sign-in is enabled; AI voice commands require App Check to
be registered on the device.

This repository is configured for the Firebase project `where-money-b9157`.
Its Android app (`com.kokorori.where_money`) is registered, Firestore is
created in `asia-south1`, the per-user rules are deployed, and Gemini Developer
API is enabled.

1. Enable Google sign-in in [Firebase Authentication](https://console.firebase.google.com/project/where-money-b9157/authentication/providers):
   choose **Google**, enable it, select a support email, and save.
2. Set the Google OAuth web client ID as the GitHub Actions repository variable
   `GOOGLE_SIGN_IN_SERVER_CLIENT_ID` under **Settings → Secrets and variables
   → Actions → Variables**. The app already has the Android debug signing
   fingerprints registered. If you switch to a production signing key, add
   that key's SHA-1 and SHA-256 fingerprints in Firebase project settings too.
3. If regenerating platform options, install and authenticate the Firebase CLI,
   then install FlutterFire:

   ```sh
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```

   Then run this from the project root:

   ```sh
   flutterfire configure --project where-money-b9157 --platforms android
   ```

4. The database and rules are already provisioned. To redeploy the included
   per-user rules after changing them:

   ```sh
   firebase deploy --only firestore:rules --project where-money-b9157
   ```

   Each signed-in user can only read and write documents under their own UID.
   The first sync uploads local data to a new account; later sign-ins restore
   that account's cloud snapshot to the device. Receipt photos remain local to
   the device and are not uploaded to Firebase Storage.
5. Before testing Firebase AI on a device, register the Android app with
   **App Check** in the Firebase Console. Debug builds use the App Check debug
   provider; register its generated debug token. Configure Play Integrity for
   Android release before enforcing App Check in production.
6. Google sign-in needs the OAuth web client ID at runtime. Run locally with:

   ```sh
   flutter run --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID --dart-define=GOOGLE_SIGN_IN_IOS_CLIENT_ID=YOUR_IOS_CLIENT_ID
   ```

   For CI builds, set `GOOGLE_SIGN_IN_SERVER_CLIENT_ID` as a repository
   variable. The current release APK uses a debug signing key; configure a
   production signing key before publishing to Google Play.

The microphone uses the device speech recognizer. When Firebase AI is
configured, the recognized text (not the audio recording) is sent to Gemini
through Firebase AI Logic for structured command interpretation. Transaction
commands still open the review form before they are saved. No Gemini API key is
embedded in the app.

## Build and validate

```sh
flutter analyze
flutter test
flutter build apk --release
```

GitHub Actions runs analysis and tests and uploads a release APK artifact when
changes are pushed to `main`.
