Release signing setup

1. Create the keystore inside android/app:
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

2. Create android/key.properties by copying android/key.properties.example and replace the placeholder values.

3. Build the signed Play Store bundle:
   flutter clean
   flutter pub get
   flutter build appbundle --release

4. Upload this file to Google Play Console:
   build/app/outputs/bundle/release/app-release.aab

Important:
- Do not upload the old debug-signed AAB.
- Keep upload-keystore.jks and key.properties safe.
