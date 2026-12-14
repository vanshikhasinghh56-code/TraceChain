# TraceChain — Digital Evidence Management System

TraceChain is a Flutter-based digital evidence management application designed to help investigators securely manage cases, upload digital evidence, verify file integrity, and maintain a chain of custody.

The application integrates Firebase Authentication and Cloud Firestore with Supabase Storage. It also provides QR-based evidence passports and administrative monitoring features.

## Key Features

### Investigator Features
- Secure email and password authentication.
- Investigator dashboard with case and evidence statistics.
- Create and manage investigation cases.
- Upload and access supported evidence files.
- SHA-256 based evidence integrity verification.
- Evidence verification status tracking.
- Chain of custody event history.
- QR code generation for evidence passports.
- QR scanning and evidence passport access.
- Case and evidence reports.

### Administrator Features
- Admin user management.
- View and monitor cases across investigators.
- View and monitor evidence records.
- Admin analytics dashboard.
- Audit monitoring.

### Security Features
- Firebase Authentication.
- Firestore user-level access control.
- Role-based access restrictions.
- Private Supabase evidence storage.
- Firebase ID token integration with Supabase.
- SHA-256 file integrity checks.
- Opaque QR registry tokens.
- QR access validation, expiry and revocation checks.
- Chain of custody event recording.

## Technology Stack

| Component | Technology |
|---|---|
| Mobile application | Flutter |
| Programming language | Dart |
| Authentication | Firebase Authentication |
| Database | Cloud Firestore |
| File storage | Supabase Storage |
| File integrity | SHA-256 |
| QR generation | qr_flutter |
| QR scanning | mobile_scanner |
| PDF reports | pdf, printing |
| File selection | file_picker |
| URL handling | url_launcher |
| Automated testing | flutter_test |
| Device integration testing | integration_test |

## Project Structure

```text
tracechain/
├── android/
├── ios/
├── lib/
│   ├── main.dart
│   ├── auth_service.dart
│   ├── case_service.dart
│   ├── evidence_service.dart
│   ├── custody_service.dart
│   ├── supabase_service.dart
│   ├── firebase_options.dart
│   ├── admin_analytics_screen.dart
│   ├── admin_users_screen.dart
│   ├── admin_all_cases_screen.dart
│   ├── admin_all_evidence_screen.dart
│   ├── admin_audit_screen.dart
│   ├── evidence_qr_screen.dart
│   ├── evidence_qr_scanner_screen.dart
│   └── evidence_passport_screen.dart
├── integration_test/
├── test/
├── docs/
├── firebase.json
├── firestore.rules
├── pubspec.yaml
└── README.md
```

Note: The tree highlights important project files; it is not an exhaustive listing.

## Requirements

- Flutter SDK compatible with the Dart SDK constraint in `pubspec.yaml`.
- Android Studio and Android SDK for Android development.
- A configured Firebase project.
- A configured Supabase project with the required private storage bucket and access policies.
- A physical Android device or Android emulator.

## Installation

1. Clone or copy the project into your development environment.
2. Open a terminal in the project directory.
3. Install Flutter dependencies:

```bash
flutter pub get
```

4. Configure Firebase for your application using your own Firebase project configuration.
5. Configure Supabase using the project's URL and publishable key.
6. Ensure the Supabase storage bucket and access policies are configured.
7. Run the application:

```bash
flutter run
```

## Firebase Configuration

TraceChain uses Firebase Authentication and Cloud Firestore.

The development Firebase project currently configured for this application is:

- Firebase project ID: `tracechain-54a91`
- Authentication: Email and Password
- Database: Cloud Firestore

Before running the project with another Firebase project, configure the platform-specific Firebase files and regenerate `firebase_options.dart` using FlutterFire CLI.

Keep Firebase credentials and configuration files under appropriate access controls. Never publish private service-account credentials.

## Supabase Configuration

TraceChain uses Supabase Storage for evidence file storage.

The configured storage bucket is:

`evidence-files`

The application uses a Firebase ID token through its Supabase access-token callback. Supabase policies must validate the intended identity and authorize access appropriately.

Important:
- Keep the evidence bucket private.
- Configure and verify Row Level Security (RLS) and storage policies.
- Never place a Supabase service-role key in the Flutter application.
- A publishable key is intended for client applications but must be protected by correct policies.
- Do not document or commit private credentials.

## Running Tests

Run static analysis:

```bash
flutter analyze
```

Run automated tests:

```bash
flutter test
```

Run automated tests with coverage:

```bash
flutter test --coverage
```

Run the physical-device integration test:

```bash
flutter test integration_test/tracechain_integration_test.dart -d <DEVICE_ID>
```

Replace `<DEVICE_ID>` with the connected device ID.

For local integration testing, Firebase Authentication and Firestore emulators can be started with:

```bash
firebase emulators:start --only auth,firestore --project tracechain-54a91
```

Keep emulator-specific configuration and rules separate from production configuration. Do not deploy local emulator-only Firestore rules to the production Firebase project.

## Build Android APK

Build a debug APK:

```bash
flutter build apk --debug
```

The generated APK is normally available at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## Quality Assurance Status

The latest recorded verification on 9 December 2026:

| Check | Result |
|---|---|
| Flutter static analysis | No issues found |
| Automated tests | 22 tests passed |
| Physical-device integration test | Passed |
| Debug APK build | Successful |
| Android APK installation | Successful |
| App launch process check | Successful |

These results describe the recorded QA run. They do not imply that every possible device, platform or production scenario has been tested.

## Documentation

Additional project documentation is maintained in the `docs/` directory.

- `PROJECT_OVERVIEW.md` — project purpose, features and scope.
- `ARCHITECTURE.md` — application architecture and data flow.
- `SETUP_GUIDE.md` — development environment and configuration.
- `TESTING_REPORT.md` — test execution and QA results.
- `USER_GUIDE.md` — application usage instructions.

## Important Security Notes

- Do not commit private keys, passwords, service-role keys or service-account JSON files.
- Do not expose evidence storage paths or private user data through QR payloads.
- Keep production Firestore and Supabase policies restrictive.
- Verify authorization on the backend, not only in the Flutter UI.
- Test security rules before any production deployment.

## License

This project is currently maintained as an academic/development project. No open-source license is declared.

## Additional Documentation

- [Project Overview](docs/PROJECT_OVERVIEW.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Setup Guide](docs/SETUP_GUIDE.md)
- [Testing Report](docs/TESTING_REPORT.md)
- [User Guide](docs/USER_GUIDE.md)
