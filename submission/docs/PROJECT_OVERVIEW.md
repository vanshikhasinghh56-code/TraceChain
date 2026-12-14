# TraceChain — Project Overview

## 1. Introduction

TraceChain is a digital evidence management system developed using Flutter and Dart. It is intended to support investigators in organizing investigation cases, storing digital evidence, checking file integrity and maintaining a record of evidence handling activities.

The application combines Firebase services for authentication and structured data with Supabase Storage for evidence files.

## 2. Problem Statement

Digital evidence must be stored and managed carefully. Investigators need a reliable way to organize case information, access evidence, verify whether a file has changed and maintain a record of important evidence-related actions.

TraceChain addresses these needs through a centralized application with authentication, case management, evidence storage, integrity verification and custody history features.

## 3. Project Objectives

- Provide secure user authentication.
- Allow investigators to create and manage cases.
- Support digital evidence uploads.
- Calculate and compare SHA-256 hashes for integrity verification.
- Maintain chain of custody event records.
- Provide QR-based evidence passport functionality.
- Provide administrative monitoring and analytics.
- Enforce access restrictions for investigator and administrator roles.

## 4. Main Modules

### Authentication
Handles user signup, login, logout and authenticated session state.

### Investigator Dashboard
Displays case and evidence summaries and provides navigation to investigator features.

### Case Management
Allows investigators to create and view their cases.

### Evidence Management
Supports evidence file selection, upload, metadata management and access.

### Integrity Verification
Uses SHA-256 hashes to check whether selected evidence matches its recorded hash.

### Chain of Custody
Records evidence-related actions with associated details and timestamps.

### QR Evidence Passport
Generates and scans QR codes using opaque registry tokens. Access is subject to validation, expiry and revocation checks.

### Administration
Provides user management, case monitoring, evidence monitoring, analytics and audit monitoring.

## 5. Technology Overview

- Flutter and Dart: application interface and application logic.
- Firebase Authentication: user authentication.
- Cloud Firestore: user profiles, case records, evidence metadata and related records.
- Supabase Storage: evidence file storage.
- SHA-256: evidence integrity verification.
- qr_flutter: QR code generation.
- mobile_scanner: QR code scanning.
- pdf and printing: PDF report functionality.

## 6. High-Level Data Flow

1. A user signs in through Firebase Authentication.
2. The application obtains the authenticated Firebase user.
3. Authorized case and evidence metadata operations use Cloud Firestore.
4. Evidence files are stored in the configured private Supabase Storage bucket.
5. Evidence integrity is checked using SHA-256.
6. Custody events are recorded for relevant evidence actions.
7. QR passport requests are validated before access is granted.
8. Administrative screens present authorized monitoring information.

## 7. Security Approach

- Authentication is handled through Firebase Authentication.
- Firestore rules restrict access to authorized users.
- Application roles distinguish investigator and administrator functionality.
- Supabase Storage is intended to remain private.
- Supabase access uses Firebase identity tokens.
- Evidence integrity uses SHA-256 hash comparison.
- QR codes use opaque registry tokens instead of exposing private storage paths or internal record identifiers.
- Expiry and revocation checks restrict QR passport access.

Security depends on correct backend rules and policies as well as application-level checks. UI restrictions alone are not a security boundary.

## 8. Project Scope

The application includes investigator workflows, administrator workflows, digital evidence handling, integrity verification, custody tracking, QR passports and reporting functionality.

The currently verified physical-device target is Android. Other configured Flutter platforms should be tested separately before being described as fully supported.

## 9. Current QA Snapshot

Recorded on 9 December 2026:

- Static analysis: passed with no issues.
- Automated tests: 22 passed.
- Physical-device integration test: passed.
- Debug APK build: successful.
- APK installation: successful.
- App process launch check: successful.

See `TESTING_REPORT.md` for the QA summary.
