

# TraceChain — System Architecture



## 1. Architecture Overview



TraceChain follows a modular Flutter application architecture. It uses Firebase services for authentication and structured data management, while Supabase Storage is used for digital evidence files.



The architecture separates the user interface, application services, backend services and evidence processing operations.



## 2. Architecture Components



### 2.1 Presentation Layer



The presentation layer contains Flutter screens used by investigators and administrators.



Investigator screens:

\- Login and Signup

\- Investigator Dashboard

\- Cases Management

\- Create Case

\- Evidence Management

\- Upload Evidence

\- Custody History

\- QR Generator

\- QR Scanner

\- Evidence Passport

\- Profile



Administrator screens:

\- Admin Analytics

\- Admin User Management

\- Admin All Cases

\- Admin All Evidence

\- Admin Audit Monitoring



### 2.2 Application Service Layer



The service layer handles application operations and backend communication.



Important services:

\- AuthService — authentication and user profile operations.

\- CaseService — case creation and retrieval.

\- EvidenceService — evidence upload and integrity-related operations.

\- CustodyService — custody event recording and retrieval.

\- SupabaseService — Supabase initialization and client access.

\- DashboardStatsService — dashboard statistics.

\- Admin services — analytics and audit-related operations.

\- CaseReportService — case report generation.



### 2.3 Authentication Layer



Firebase Authentication provides email and password authentication.



After authentication, the application uses the authenticated Firebase user identity for authorized operations.



User roles distinguish investigator and administrator access.



### 2.4 Database Layer



Cloud Firestore stores structured application data, including:

\- User profiles

\- Case information

\- Evidence metadata

\- Verification information

\- Custody history

\- QR registry information

\- Administrative audit-related records



The user-specific case data follows this general hierarchy:



```text

users/

&#x20; {userId}/

&#x20;   cases/

&#x20;     {caseId}/

&#x20;       evidence/

&#x20;         {evidenceId}/

&#x20;           custody\_events/

```



Exact collection structures should follow the implemented services and Firestore rules.



### 2.5 File Storage Layer



Supabase Storage is used to store evidence files.



Configured bucket:



`evidence-files`



The bucket is intended to remain private. Access should be controlled through appropriate storage policies and authenticated identity validation.



## 3. Evidence Integrity Workflow



1\. Investigator selects an evidence file.

2\. Application reads the file contents.

3\. SHA-256 hash is calculated.

4\. Evidence file is uploaded to the configured storage bucket.

5\. Evidence metadata and hash are recorded in Firestore.

6\. During verification, the selected file is hashed again.

7\. The calculated hash is compared with the stored original hash.

8\. Verification status is updated according to the comparison.



A matching SHA-256 hash indicates that the compared file contents match, subject to the integrity of the stored reference hash and verification process.



## 4. Chain of Custody Workflow



1\. An evidence-related action occurs.

2\. The application records a custody event.

3\. The event is associated with the relevant case and evidence.

4\. Event details and timestamps are stored.

5\. Authorized users can review custody history.



## 5. QR Evidence Passport Workflow



1\. An authorized user generates an evidence QR code.

2\. The QR code contains an opaque registry token.

3\. A user scans the QR code.

4\. The application validates the registry token.

5\. Ownership and access authorization are checked.

6\. Expiry and revocation conditions are checked.

7\. Access is allowed or denied according to the validation result.



Private storage paths and sensitive internal identifiers should not be exposed in QR payloads.



## 6. Administrative Workflow



Administrators can access authorized administrative modules for:

\- User management

\- Case monitoring

\- Evidence monitoring

\- Analytics

\- Audit monitoring



Administrative authorization must be enforced by backend access controls, not only by hiding screens in the user interface.



## 7. Security Architecture



TraceChain uses multiple security mechanisms:



\- Firebase Authentication for user identity.

\- Firestore Security Rules for database access restrictions.

\- Role-based authorization for investigator and administrator workflows.

\- Private Supabase Storage for evidence files.

\- Firebase ID token integration for Supabase authentication.

\- SHA-256 for file integrity comparison.

\- Opaque QR registry tokens.

\- QR expiry and revocation validation.

\- Custody event records for evidence activity tracking.



All production backend policies must be reviewed and tested before deployment.



## 8. High-Level Architecture Diagram



```mermaid

flowchart TD

&#x20;   A\[Investigator / Administrator] --> B\[TraceChain Flutter App]



&#x20;   B --> C\[Presentation Layer]

&#x20;   C --> D\[Application Services]



&#x20;   D --> E\[Firebase Authentication]

&#x20;   D --> F\[Cloud Firestore]

&#x20;   D --> G\[Supabase Storage]



&#x20;   D --> H\[Evidence Processing]

&#x20;   H --> I\[SHA-256 Verification]

&#x20;   H --> J\[Chain of Custody]

&#x20;   H --> K\[QR Evidence Passport]



&#x20;   E --> L\[Authenticated User Identity]

&#x20;   F --> M\[Cases and Evidence Metadata]

&#x20;   G --> N\[Private Evidence Files]

```



## 9. Architecture Scope



The documented architecture represents the current Android-tested Flutter application and its Firebase and Supabase integrations.



Other configured Flutter platforms require separate platform testing before being considered fully verified.




