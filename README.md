<p align="center">
  <img src="assets/images/medico-logo.png" width="295" alt="Medico">
</p>

<h1 align="center">Your health. Closer to care.</h1>

<p align="center">
  Find a doctor, book a visit and keep your consultation notes in one Android app.
</p>

<p align="center">
  <strong>Flutter</strong> &nbsp; · &nbsp; Dart &nbsp; · &nbsp; Firebase &nbsp; · &nbsp; Agora &nbsp; · &nbsp; OpenAI
</p>

<p align="center">
  <a href="#screens">Screens</a> &nbsp; / &nbsp;
  <a href="#features">Features</a> &nbsp; / &nbsp;
  <a href="#quick-start">Quick start</a> &nbsp; / &nbsp;
  <a href="#firebase">Firebase</a> &nbsp; / &nbsp;
  <a href="#structure">Codebase</a> &nbsp; / &nbsp;
  <a href="#tests">Tests</a> &nbsp; / &nbsp;
  <a href="#deploy">Deploy</a>
</p>

<a id="screens"></a>

## 📱 Inside Medico

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/assets/screens/welcome.png" width="270" alt="Medico welcome screen with a medical kit and account options"></td>
    <td width="33%" align="center"><img src="docs/assets/screens/sign-in.png" width="270" alt="Sign-in form with email, password and account recovery"></td>
    <td width="33%" align="center"><img src="docs/assets/screens/doctor-profile.png" width="270" alt="Example doctor profile with specialty, fee and availability"></td>
  </tr>
  <tr>
    <th>Welcome</th>
    <th>Sign in</th>
    <th>Doctor profile</th>
  </tr>
</table>

The images above are rendered from the Flutter screens. The doctor profile uses fictional data.

<a id="features"></a>

## 🩺 What each person can do

| Role | In the app |
| --- | --- |
| <img src="docs/assets/icons/person.svg" width="20" alt=""> **Patient** | Find a doctor by name, specialty or fee. Book or reschedule a visit, upload a report and save a consultation PDF. |
| <img src="docs/assets/icons/heart.svg" width="20" alt=""> **Doctor** | Submit credentials, set fees and availability, respond to requests, and issue visit summaries with optional prescriptions. |
| <img src="docs/assets/icons/shield.svg" width="20" alt=""> **Administrator** | Review applications, publish or hide listings, suspend or restore accounts and cancel upcoming appointments. |

### From booking to follow-up

| <img src="docs/assets/icons/calendar.svg" width="28" alt=""> Book | <img src="docs/assets/icons/video.svg" width="28" alt=""> Meet | <img src="docs/assets/icons/file.svg" width="28" alt=""> Follow up |
| --- | --- | --- |
| Review the fee and request a time. The slot stays reserved while the doctor decides. | Once confirmed, both participants can chat. Video opens 10 minutes before the visit and closes 15 minutes after its scheduled end. | The doctor issues a summary. Chat becomes read-only, and the patient can print or save the PDF. |

- **✨ Visit assistant** helps patients organize symptoms, an optional photo and questions for the clinician. It requires verified email and consent before sending information to OpenAI. It does not diagnose conditions.
- **🔔 Notifications** cover appointment changes, messages, application reviews and reminders. Push alerts omit clinical details.
- **💳 Earnings** total the fees recorded for completed consultations. The app does not collect payments or issue payouts.

<a id="quick-start"></a>

## 🚀 Quick start

> [!IMPORTANT]
> Android is the configured target. The checked-in configuration points to `medico-34a64`. Use a separate development project and synthetic data for testing. Complete [Firebase setup](#firebase) before testing sign-in.

| Component | Development environment |
| --- | --- |
| Mobile app | Flutter 3.50 · Dart 3.13.2 or later in the Dart 3 series · Android SDK 37 |
| Cloud Functions | Node.js 24 · npm · Firebase CLI |
| Firestore emulator | Java 21 or later |

From the repository root, install the dependencies and launch the app.

```powershell
flutter pub get
npm --prefix functions ci
flutter devices
flutter run
```

If several devices are connected, use `flutter run -d DEVICE_ID`. Run `flutter pub get` again after plugin changes to refresh Android registration.

<a id="firebase"></a>

## 🔥 Firebase setup

1. **Select the project.** Run `firebase use` and verify the target. When switching projects, regenerate the FlutterFire Android configuration for `com.medico.medico` and review the project ID in the [admin script](functions/scripts/grant-admin.js).
2. **Enable Email/Password authentication.** Create the default Firestore database. The app checks suspension and role access immediately after sign-in.
3. **Review access rules.** Compare [firestore.rules](firestore.rules) with existing documents before deployment. Profile-only rules block account routing, doctor search and booking.
4. **Configure private images.** Create a Storage bucket and review [storage.rules](storage.rules). Grant the Storage rules service permission to check Firestore suspension records when prompted.
5. **Enable notifications.** Configure Cloud Messaging for Android and opt in under **Notifications** on each device. Review billing before enabling Storage, Functions and scheduled jobs.

<details>
<summary><strong>🔑 Integration settings and secrets</strong></summary>

| Service | Configuration |
| --- | --- |
| [Agora video](functions/src/video.js) | Match the Agora app ID to the certificate stored in `AGORA_APP_CERTIFICATE`. |
| [Visit assistant](functions/src/visit-assistant.js) | Configure `OPENAI_API_KEY` on the backend. Optionally set `MEDICO_AI_MODEL`. |
| [Notifications](functions/src/notifications.js) | Deploy the visit, message and application triggers and the scheduled reminder. |

Keep local test secrets in the ignored `functions/.secret.local` file. Never commit private keys, signing credentials or patient data.

</details>

<details>
<summary><strong>👥 Create patient, doctor and admin accounts</strong></summary>

1. **Administrator** — Create an account and verify its email. From a trusted workstation with authorized Application Default Credentials, run the command below. The script targets `medico-34a64`. Sign out and back in to refresh the admin claim.

   ```powershell
   node functions/scripts/grant-admin.js VERIFIED_UID --confirm
   ```

2. **Doctor** — Apply at registration or from Profile. An administrator verifies the credentials before approving. Each listing needs a unique `userId`. Set a fee before adding availability. New listings start at PKR 0.
3. **Patient** — Sign in with a separate account and request one of the doctor's available slots.

Store private information in `profiles/{uid}`. Keep only professional information in `doctors/{doctorId}`. Editing a private profile does not grant doctor or admin permissions. Account suspension hides linked doctor listings. Review and republish them separately after restoring access.

</details>

<details>
<summary><strong>📲 Connect Android to the local Functions emulator</strong></summary>

Start Functions in one terminal.

```powershell
firebase emulators:start --only functions
```

In a second terminal, choose the command for your device.

```powershell
# Android emulator
flutter run --dart-define=FUNCTIONS_HOST=10.0.2.2

# Physical phone connected over USB
adb reverse tcp:5001 tcp:5001
flutter run --dart-define=FUNCTIONS_HOST=127.0.0.1
```

**Only Functions switches to the local emulator.** Authentication, Firestore and Storage still use the configured cloud project. Omitting `FUNCTIONS_HOST` uses deployed Functions.

</details>

<a id="structure"></a>

## 🗂️ Explore the codebase

Each screen lives in its own `snake_case_screen.dart` file under `lib/features/<feature>/screens/`. Shared widgets and services live in [lib/core](lib/core). Start with [main.dart](lib/main.dart) and [AuthGate](lib/features/auth/widgets/auth_gate.dart) to follow the sign-in flow.

| Area | Source |
| --- | --- |
| 🔐 Accounts | [Authentication](lib/features/auth) · [Patient profile](lib/features/patient) |
| 📅 Scheduling | [Doctor directory](lib/features/doctor_directory) · [Booking screens](lib/features/appointments/screens) · [Appointment transactions](lib/features/appointments/services/appointment_service.dart) |
| 🏥 Clinic | [Doctor dashboard](lib/features/doctor) · [Administration](lib/features/admin) |
| 💬 Consultations | [Chat](lib/features/chat) · [Video lobby and calls](lib/features/video_call) |
| 📋 Patient tools | [Records](lib/features/records) · [Notifications](lib/features/notifications) · [Visit assistant](lib/features/visit_assistant) |
| ☁️ Backend | [Cloud Functions](functions/src) · [Administrative scripts](functions/scripts) |
| 🧪 Verification | [Flutter tests](test/features) · [Backend tests](test/backend) |

<a id="tests"></a>

## 🧪 Testing

```powershell
dart format --output=none --set-exit-if-changed lib test
dart analyze lib test
flutter test
node --test test/backend/functions.test.cjs
firebase emulators:exec --only firestore --project demo-medico "node test/backend/firestore.integration.mjs"
```

The [Firestore integration script](test/backend/firestore.integration.mjs) accepts only loopback emulator addresses. It checks account isolation, unauthorized publishing, booking consistency, approvals, chat permissions and cancellation.

<details>
<summary><strong>✅ End-to-end checklist</strong></summary>

- [ ] Try booking the same half-hour slot from two patient accounts. Only one reservation should succeed.
- [ ] Reject a request and confirm that the slot reopens. Reschedule another visit and check that the original slot is released only after the replacement succeeds.
- [ ] Confirm a visit and test messages, read receipts, camera and microphone on two devices.
- [ ] After the start time, issue a summary and verify that the patient can export it as a PDF.
- [ ] Confirm that unrelated accounts cannot open private records or messages. Test notification delivery and account suspension.

</details>

<a id="deploy"></a>

## 📦 Deployment

> [!WARNING]
> These commands change the selected cloud project. Review backups, permissions, billing and test results first. Replace `YOUR_PROJECT_ID` with the intended target.

```powershell
firebase functions:secrets:set AGORA_APP_CERTIFICATE --project YOUR_PROJECT_ID
firebase functions:secrets:set OPENAI_API_KEY --project YOUR_PROJECT_ID
firebase deploy --only "firestore:rules,storage" --project YOUR_PROJECT_ID
firebase deploy --only functions --project YOUR_PROJECT_ID
flutter build apk --debug
```

For video alone, select `--only functions:getAgoraToken`. The debug APK appears in `build/app/outputs/flutter-apk/app-debug.apk`.

Before distribution, replace debug signing in [the Android build configuration](android/app/build.gradle.kts) with a private release key. Review privacy, retention, third-party processing and clinical workflows before using real patient information.

<p align="center">
  <img src="assets/images/medical-kit-3d.png" width="96" alt=""><br>
  <a href="#screens">Back to screens ↑</a>
</p>
