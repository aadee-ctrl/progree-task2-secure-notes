# Task 2 – Secure Notes (Flutter + SQLCipher)
- CRUD on a local AES-256 encrypted SQLite DB (`sqflite_sqlcipher`).
- Encryption key: random 256-bit, generated on first launch, stored in Keychain/Keystore (`flutter_secure_storage`).
- Responsive UI (1/2/3 column grid), form validation, search, swipe-to-delete with undo.

## Run
```
flutter create . --platforms=android,ios
flutter pub get
flutter run
```
Android: set `minSdkVersion 21` (or higher, 23 recommended for secure storage) in android/app/build.gradle.
