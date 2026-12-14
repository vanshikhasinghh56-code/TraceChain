\# TraceChain — Setup Guide



\## 1. Introduction



This guide explains how to configure, run, test, and build the TraceChain application locally.



\## 2. Prerequisites



Install the following tools:



\- Flutter SDK (stable channel)

\- Dart SDK (included with Flutter)

\- Android Studio

\- Android SDK and platform tools

\- Visual Studio Code or another code editor

\- Git

\- A Firebase account

\- A Supabase account



Verify Flutter installation:



```powershell

flutter doctor

flutter --version

dart --version

```



\## 3. Get the Project Ready



Open PowerShell and navigate to the project:



```powershell

cd C:\\Projects\\tracechain

```



Install dependencies:



```powershell

flutter pub get

```



\## 4. Firebase Configuration



TraceChain uses Firebase Authentication and Cloud Firestore.



1\. Open the Firebase Console.

2\. Select the existing TraceChain Firebase project.

3\. Confirm Email/Password authentication is enabled.

4\. Confirm Cloud Firestore is configured.

5\. Keep the Firebase project on the Spark (free) plan.



The project already contains Firebase configuration files, including:



\- `firebase.json`

\- `lib/firebase\_options.dart`

\- `firestore.rules`



Do not overwrite existing Firebase configuration without reviewing it first.



\*\*Important:\*\* Do not upgrade to a paid Firebase plan as part of this setup.



\## 5. Supabase Configuration



TraceChain uses Supabase Storage for evidence files.



1\. Open the Supabase project associated with TraceChain.

2\. Confirm the `evidence-files` storage bucket exists.

3\. Confirm that the bucket is private.

4\. Review the existing Storage policies before making changes.



Never put a Supabase service-role key or other secret key in Flutter client code or documentation. Use only the intended client-side publishable configuration.



\## 6. Run the Application



Connect an Android device with USB debugging enabled.



Check connected devices:



```powershell

flutter devices

```



Run the application:



```powershell

flutter run

```



\## 7. Run Automated Tests



Run static analysis:



```powershell

flutter analyze

```



Run automated tests:



```powershell

flutter test

```



Run the physical-device integration test:



```powershell

flutter test integration\_test/tracechain\_integration\_test.dart -d <DEVICE\_ID>

```



Replace `<DEVICE\_ID>` with the device ID shown by `flutter devices`.



\## 8. Build Android APK



Build a debug APK:



```powershell

flutter build apk --debug

```



Build a release APK:



```powershell

flutter build apk --release

```



The APK output directory is:



`build/app/outputs/flutter-apk/`



\## 9. Local Firebase Emulator Notes



The project includes local Firebase Emulator configuration.



Use emulator-specific rules only for local testing. Do not deploy permissive emulator rules to production.



\## 10. Troubleshooting



\### Flutter dependencies



```powershell

flutter clean

flutter pub get

```



\### Device not detected



```powershell

adb devices

flutter devices

```



Check USB debugging and approve the device authorization prompt.



\### Analyze project errors



```powershell

flutter analyze

```



Review the reported file and line before making code changes.



\## 11. Security and Cost Notes



\- Keep Firebase on the Spark free plan.

\- Do not expose service-role keys or private credentials.

\- Keep evidence storage private.

\- Do not weaken production Firestore or Storage security rules.

\- Review billing implications before enabling any paid service.



\## 12. Project Documentation



See the following documents for more information:



\- `README.md`

\- `docs/PROJECT\_OVERVIEW.md`

\- `docs/ARCHITECTURE.md`

\- `docs/SETUP\_GUIDE.md`



