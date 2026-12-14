\# TraceChain — Testing and Quality Assurance Report



\*\*Report Date:\*\* 9 December 2026



\## 1. Purpose



This report records the testing and quality assurance activities completed for the TraceChain application.



\## 2. Testing Environment



\- Operating System: Windows 10

\- Framework: Flutter 3.44.4

\- Language: Dart 3.12.2

\- Target Platform: Android

\- Test Device: OnePlus Android device

\- Backend: Firebase and Supabase



\## 3. Static Code Analysis



\*\*Command:\*\*



```powershell

flutter analyze

```



\*\*Result:\*\* Passed



No issues were found during the final static analysis run.



\## 4. Automated Tests



\*\*Command:\*\*



```powershell

flutter test --coverage

```



\*\*Result:\*\* Passed



\- 22 automated tests passed.

\- No test failures were reported.



A coverage report was generated. This report does not claim 100% coverage of the entire application.



\## 5. Integration Testing



\*\*Command:\*\*



```powershell

flutter test integration\_test/tracechain\_integration\_test.dart -d 3K364S00A9C00000

```



\*\*Result:\*\* Passed



The physical-device integration test completed successfully.



\## 6. Android Build Verification



\*\*Command:\*\*



```powershell

flutter build apk --debug

```



\*\*Result:\*\* Passed



The debug APK was generated successfully.



Output:



`build/app/outputs/flutter-apk/app-debug.apk`



\## 7. Device Installation and Launch



The generated debug APK was installed on the connected OnePlus Android device using ADB.



\*\*Installation result:\*\* Successful.



The application launch command completed and an application process was detected.



Note: Process detection confirms that the application process started. It does not independently verify the visual rendering of every screen or every manual user workflow.



\## 8. Security and Functional Testing Summary



The project QA process included checks across the following areas:



\- Firebase authentication and user access control.

\- Firestore role-based access restrictions.

\- Private Supabase evidence storage.

\- Evidence integrity verification using SHA-256.

\- Chain of Custody functionality.

\- QR Evidence Passport access restrictions and revocation.

\- Admin and Investigator workflows.



Previously completed security and functional checks were recorded during the project's earlier development phases

