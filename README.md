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

Firebase is optional until configured. Without a project, the app continues to
store data locally and voice commands use the built-in parser.

1. Create a Firebase project in the [Firebase Console](https://console.firebase.google.com/).
2. Install and authenticate the Firebase CLI, then install FlutterFire:

   ```sh
   npm install -g firebase-tools
   firebase login
   dart pub global activate flutterfire_cli
   ```

3. From the project root, register the Flutter apps and generate the platform
   options file (this replaces the placeholder `lib/firebase_options.dart`):

   ```sh
   flutterfire configure --project YOUR_FIREBASE_PROJECT_ID
   ```

4. In Firebase Console, enable **Google** under Authentication providers and
   create a Cloud Firestore database. Add the Android app's SHA-1/SHA-256
   fingerprints to Firebase for Google sign-in. For iOS, configure the reversed
   client ID URL scheme as required by Google Sign-In.
5. Deploy the included per-user Firestore rules:

   ```sh
   firebase use --add
   firebase deploy --only firestore:rules
   ```

   Each signed-in user can only read and write documents under their own UID.
   The first sync uploads local data to a new account; later sign-ins restore
   that account's cloud snapshot to the device. Receipt photos remain local to
   the device and are not uploaded to Firebase Storage.
6. To enable AI voice interpretation, open **AI Services → AI Logic** in the
   Firebase Console, choose the Gemini Developer API (the recommended
   no-billing setup), complete its setup, and register App Check. Debug builds
   use App Check debug providers; register the displayed debug token in the
   console. Configure Play Integrity for Android release and an Apple
   attestation provider for iOS before enforcing App Check in production.
7. Google sign-in needs the OAuth web client ID at runtime. Run locally with:

   ```sh
   flutter run --dart-define=GOOGLE_SIGN_IN_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID --dart-define=GOOGLE_SIGN_IN_IOS_CLIENT_ID=YOUR_IOS_CLIENT_ID
   ```

   Set `GOOGLE_SIGN_IN_SERVER_CLIENT_ID` and (for iOS builds)
   `GOOGLE_SIGN_IN_IOS_CLIENT_ID` as repository variables for CI builds.
   The current release APK uses a debug signing key; configure a production
   signing key and register it with Play Integrity before enabling enforced
   release App Check.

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
