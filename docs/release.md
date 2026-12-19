# Releasing FlowSafe (Android)

1. Create an upload key once, on your own machine, and keep it safe and backed
   up. Losing it can block updates. Never commit it.

   keytool -genkey -v -keystore ~/flowsafe-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload

2. Create `android/key.properties` (already git-ignored) with:

   storePassword=...
   keyPassword=...
   keyAlias=upload
   storeFile=/full/path/to/flowsafe-upload.jks

3. Build: `flutter build appbundle --release`. Without key.properties the build
   is signed with the debug key and must not be published.

4. Before publishing, check on a release build: no INTERNET permission in the
   merged manifest, the app switcher hides the screen (FLAG_SECURE), the app
   lock works, a backup can be created and restored.

iOS needs a Mac: signing, Keychain behaviour, Face ID and the privacy cover are
all unverified until tested there.

## This machine's setup
An upload key was generated on this PC at `C:\Users\patel\flowsafe-keys\flowsafe-upload.jks`, and `android/key.properties` (git-ignored) points to it. Back up both the `.jks` file and the password in `key.properties` somewhere safe (a password manager and an offline copy). Enrol in Play App Signing when creating the app: then Google holds the real signing key and a lost upload key can be reset through Play support.
