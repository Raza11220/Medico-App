<p align="center">
  <img src="assets/images/medico-logo.png" width="295" alt="Medico">
</p>

<h1 align="center">Better care, closer to you.</h1>

<p align="center">
  Find a doctor, book a visit and keep your consultation notes in one Android app.
</p>

<p align="center">
  <strong>Flutter</strong>   ·   Dart   ·   Firebase   ·   Agora   ·   OpenAI
</p>

<p align="center">
  <a href="#screens">Screens</a>   /  
  <a href="#features">Features</a>   /  
  <a href="#quick-start">Quick start</a>   /  
  <a href="#firebase">Firebase</a>   /  
  <a href="#structure">Codebase</a>   /  
  <a href="#tests">Tests</a>   /  
  <a href="#deploy">Deploy</a> &nbsp; / &nbsp;
  <a href="#diagrams">Diagrams</a>
</p>

## Android pre-release · 1.0.0+1

**[Download Medico for Android](https://github.com/Raza11220/Medico-App/releases/download/v1.0.0-appcheck.1/Medico-v1.0.0-Android-ARM64.apk)** · ARM64 · Android 7.0 or later · [Release notes and SHA-256](https://github.com/Raza11220/Medico-App/releases/tag/v1.0.0-appcheck.1)

This preview connects to live Firebase services. Use fictional data only. Installation, sign-in and the doctor list were tested on a Redmi 23053RN02A. App Check enforcement remains off pending verification.

| Build             | Details                                                            |
| ----------------- | ------------------------------------------------------------------ |
| Package           | `com.medico.medico`                                              |
| Android           | Minimum API 24 · Target API 36                                    |
| ARM64 release     | 209.7 MB · [Build and install](#android-release)                   |
| Backend           | Firebase Authentication, Firestore, Cloud Functions and FCM        |
| External services | Agora video tokens and OpenAI require configured backend functions |

Use separate patient, doctor and administrator accounts for the [device checklist](#device-checks).

### Verification for this release

| Check                   | Result                                                                                      |
| ----------------------- | ------------------------------------------------------------------------------------------- |
| Flutter                 | 56 tests passed, including rescheduling and symptom editing on a 320 × 640 screen          |
| Node.js                 | 11 backend and notification worker tests passed                                             |
| Firestore emulator      | Passed profile isolation, doctor verification, booking, confirmation, chat and cancellation |
| Additional rules checks | 14 private photo, 11 complaint and 8 credential checks passed                               |
| Live services           | Two-device calls, phone push delivery and cloud AI still need a live release test           |

<a id="diagrams"></a>

## System design

These diagrams follow the Android v1.0.0 implementation at commit `d16ee7f`. Open the [nine-page PDF](docs/diagrams/Medico-Diagrams.pdf) for printing or edit the [draw.io source](docs/diagrams/Medico-Diagrams.drawio) in diagrams.net.

| View | Diagrams |
| --- | --- |
| Architecture | [Android, Firebase and external services](docs/diagrams/01-Architecture.png) |
| UML | [Use cases](docs/diagrams/02-Use-cases.png) · [Booking classes](docs/diagrams/03-Classes.png) · [Booking sequence](docs/diagrams/04-Sequence.png) · [Appointment states](docs/diagrams/05-State.png) |
| Firestore ERD | [Consultations](docs/diagrams/06-Clinical-ERD.png) · [Accounts and private records](docs/diagrams/07-Account-ERD.png) |
| Data flow | [Level 0 context](docs/diagrams/08-Context-DFD.png) · [Level 1 processes](docs/diagrams/09-Process-DFD.png) |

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

<details>
<summary><strong>🗺️ Explore the 34 Figma frames and their Flutter screens</strong></summary>

The table links each design to its main screen. Registration, booking and video calls also use additional steps. The [SVG icons](assets/icons) and [images](assets/images) ship with the app. Sample portraits appear only on demo doctor profiles and their related visits.

| Frame | Design                  | Flutter entry point                                                                                 |
| ----- | ----------------------- | --------------------------------------------------------------------------------------------------- |
| 01    | Splash                  | [splash_screen.dart](lib/features/auth/screens/splash_screen.dart)                                   |
| 02    | Welcome                 | [welcome_screen.dart](lib/features/auth/screens/welcome_screen.dart)                                 |
| 03    | Sign in                 | [auth_screen.dart](lib/features/auth/screens/auth_screen.dart)                                       |
| 04    | Create account          | [create_account_screen.dart](lib/features/auth/screens/create_account_screen.dart)                   |
| 05    | Patient profile         | [edit_patient_profile_screen.dart](lib/features/patient/screens/edit_patient_profile_screen.dart)    |
| 06    | Home                    | [patient_home_screen.dart](lib/features/patient/screens/patient_home_screen.dart)                    |
| 07    | Symptom checker         | [visit_assistant_screen.dart](lib/features/visit_assistant/screens/visit_assistant_screen.dart)      |
| 08    | AI guidance             | [guidance_screen.dart](lib/features/visit_assistant/screens/guidance_screen.dart)                    |
| 09    | Find doctors            | [doctor_search_screen.dart](lib/features/doctor_directory/screens/doctor_search_screen.dart)         |
| 10    | Doctor profile          | [doctor_profile_screen.dart](lib/features/doctor_directory/screens/doctor_profile_screen.dart)       |
| 11    | Book appointment        | [choose_date_screen.dart](lib/features/appointments/screens/choose_date_screen.dart)                 |
| 12    | Appointment details     | [appointment_details_screen.dart](lib/features/appointments/screens/appointment_details_screen.dart) |
| 13    | Health records          | [medical_records_screen.dart](lib/features/records/screens/medical_records_screen.dart)              |
| 14    | My appointments         | [my_appointments_screen.dart](lib/features/patient/screens/my_appointments_screen.dart)              |
| 15    | Video consultation      | [video_call_screen.dart](lib/features/video_call/screens/video_call_screen.dart)                     |
| 16    | Doctor chat             | [appointment_chat_screen.dart](lib/features/chat/screens/appointment_chat_screen.dart)               |
| 17    | E-prescription          | [consultation_summary_screen.dart](lib/features/records/screens/consultation_summary_screen.dart)    |
| 18    | Reset password          | [reset_password_screen.dart](lib/features/auth/screens/reset_password_screen.dart)                   |
| 19    | Notifications           | [notifications_screen.dart](lib/features/notifications/screens/notifications_screen.dart)            |
| 20    | Profile & settings      | [patient_profile_screen.dart](lib/features/patient/screens/patient_profile_screen.dart)              |
| 21    | Help & complaints       | [help_screen.dart](lib/features/support/screens/help_screen.dart)                                    |
| 22    | Doctor verification     | [doctor_application_screen.dart](lib/features/doctor/screens/doctor_application_screen.dart)         |
| 23    | Doctor dashboard        | [doctor_dashboard_screen.dart](lib/features/doctor/screens/doctor_dashboard_screen.dart)             |
| 24    | Manage availability     | [doctor_availability_screen.dart](lib/features/doctor/screens/doctor_availability_screen.dart)       |
| 25    | Appointment requests    | [appointment_requests_screen.dart](lib/features/doctor/screens/appointment_requests_screen.dart)     |
| 26    | Patient medical history | [patient_history_screen.dart](lib/features/doctor/screens/patient_history_screen.dart)               |
| 27    | Write e-prescription    | [complete_visit_screen.dart](lib/features/doctor/screens/complete_visit_screen.dart)                 |
| 28    | Admin dashboard         | [admin_dashboard_screen.dart](lib/features/admin/screens/admin_dashboard_screen.dart)                |
| 29    | Doctor verification     | [doctor_management_screen.dart](lib/features/admin/screens/doctor_management_screen.dart)            |
| 30    | User management         | [patient_management_screen.dart](lib/features/admin/screens/patient_management_screen.dart)          |
| 31    | Complaints management   | [complaints_management_screen.dart](lib/features/admin/screens/complaints_management_screen.dart)    |
| 32    | Check a skin photo      | [skin_photo_screen.dart](lib/features/visit_assistant/screens/skin_photo_screen.dart)                |
| 33    | Review your photo       | [review_photo_screen.dart](lib/features/visit_assistant/screens/review_photo_screen.dart)            |
| 34    | Image assessment        | [image_assessment_screen.dart](lib/features/visit_assistant/screens/image_assessment_screen.dart)    |

</details>

<a id="features"></a>

## 🩺 What each person can do

| Role                     | In the app                                                                                                                                |
| ------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------- |
|  **Patient**       | Find a doctor by name, specialty or fee. Book or reschedule a visit, upload a report and save a consultation PDF.                         |
|  **Doctor**        | Submit credentials, set fees and availability, respond to requests, and issue visit summaries with optional prescriptions.                |
|  **Administrator** | Review applications, publish or hide listings, suspend or restore accounts, cancel upcoming appointments and respond to support requests. |

### 💬 Help and complaints

Patients and doctors can open **Help & complaints** in their profile or settings. Each request shows the latest administrator reply. Administrators can send an update or resolve the request from **Complaints**. Deploy the updated [Firestore rules](firestore.rules) before testing this flow.

### From booking to follow-up

|  Book                                                                                |  Meet                                                                                                                              |  Follow up                                                                                      |
| ------------------------------------------------------------------------------------ | ---------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------- |
| Review the fee and request a time. The slot stays reserved while the doctor decides. | Once confirmed, both participants can chat. Video opens 10 minutes before the visit and closes 15 minutes after its scheduled end. | The doctor issues a summary. Chat becomes read-only, and the patient can print or save the PDF. |

- **Visit assistant** prepares questions from notes and an optional photo after email verification and consent. The Android USB demo uses local Ollama. Standard builds use the configured cloud function.
- **🔔 Notifications** cover appointment changes, messages, application reviews and reminders. Push alerts omit clinical details.
- **💳 Earnings** total the fees recorded for completed consultations. The app does not collect payments or issue payouts.

<a id="quick-start"></a>

## 🚀 Quick start

> [!IMPORTANT]
> This release targets Android. The local Firebase configuration points to `medico-34a64`. Use a separate development project and synthetic data for testing. Complete [Firebase setup](#firebase) before testing sign-in.

| Component          | Development environment                                                     |
| ------------------ | --------------------------------------------------------------------------- |
| Mobile app         | Flutter 3.50 · Dart 3.13.2 or later in the Dart 3 series · Android SDK 37 |
| Cloud Functions    | Node.js 24 · npm · Firebase CLI                                           |
| Firestore emulator | Java 21 or later                                                            |

From the repository root, install the dependencies and launch the app.

```powershell
flutter pub get
npm --prefix functions ci
flutter devices
flutter run
```

If several devices are connected, use `flutter run -d DEVICE_ID`. Run `flutter pub get` again after plugin changes to refresh Android registration.

### Optional browser preview on Windows

In PowerShell, run the following from the project root.

```powershell
flutter pub get
powershell -NoProfile -ExecutionPolicy Bypass -File .\tool\run_web.ps1
```

Open the printed address in Edge or Chrome once Flutter finishes building. Allow the server on private networks only. Keep the terminal open and press `q` to stop. If multiple networks are active, pass `-Address` followed by the laptop's Wi-Fi IPv4 address. Use only disposable test accounts and fictional records over local HTTP. Use HTTPS for any real deployment. The browser uses the in-app notification inbox.

### Native builds

| Target  | Setup                                                                                                                                                                                                                                                                                                         |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Android | Run `flutter run -d DEVICE_ID`. For local Ollama testing use the USB script below.                                                                                                                                                                                                                          |
| Windows | Install Visual Studio with Desktop development with C++ and the Windows SDK. Enable Developer Mode for plugin symlinks. Run `flutter doctor -v`, then `flutter run -d windows`. The desktop debug build uses local Ollama. Use the file picker for photos. Video and device push are disabled on desktop. |

### Private image testing

Use synthetic JPEG or PNG samples only. From Profile choose **Change private photo**. Return to Profile to verify the saved copy, then try **Remove**. Under **Health records** choose **Add personal record**, attach a test image, save it and reopen it. Deleting the record also deletes the image in the same batch.

The app saves a compressed JPEG of at most 700 KiB. Keep original reports separately. Firestore reads, writes and storage count toward the project's quota. The [emulator tests](#tests) check access and atomic writes in the isolated demo project.

### Local AI photo demo on Android

Start Ollama with the `qwen3.5:4b` model installed. Connect one trusted Android phone with USB debugging authorized. Keep the terminal open during the demo.

```powershell
flutter pub get
powershell -NoProfile -File .\tool\run_local_ai.ps1
```

1. Sign in as a verified patient and open **Check symptoms**. Confirm the **Local AI via USB** notice.
2. Enter fictional notes. Choose **Check a skin photo** and capture a test image or select a JPEG. Review the preview and tap **Use this photo**.
3. Confirm consent and select **Analyze photo**. Allow up to four minutes for the model. Check the observation, three questions and doctor search. Removing the photo returns to text-only mode.
4. Press `q` in the terminal when finished. The script removes any USB mapping it created.

The debug flag `MEDICO_LOCAL_AI=true` routes notes and resized photos to the connected computer over ADB reverse on port 11434. Firebase authentication still needs internet. There is no cloud AI fallback in this mode. Use synthetic test data only. The model can misinterpret images and cannot diagnose or assess urgency.

### Automatic alerts for a supervised demo

Use [notification-worker.js](functions/src/notification-worker.js) with a test patient in `medico-34a64`. Run only one worker and leave the equivalent Cloud Functions triggers disabled to avoid duplicates. Use test accounts and synthetic data. Firestore reads and writes count toward your quota.

Upload the single script to your Cloud Shell home directory. Authorize Cloud Shell for the project using your own account with Firestore and FCM access. No key file is required.

```bash
mkdir -p ~/medico-notifications
cp ~/notification-worker.js ~/medico-notifications/ && cd ~/medico-notifications
npm install firebase-admin@13
read -rp "Test patient UID: " PATIENT_UID
node ~/medico-notifications/notification-worker.js "$PATIENT_UID"
```

Wait for **Ready**. Create a new appointment, confirm it on the doctor account, then send a message to the patient. Check the in-app inbox and the opted-in phone. Alerts contain generic text. The worker skips old events, ignores read receipts and only sends chat alerts to the other participant. An inbox write can succeed even if FCM fails. Stop with Ctrl+C. Events during downtime are not replayed. Scheduled reminders and application reviews are outside this demo.

A current worker prints **Medico worker v2** and the patient push registration state before **Ready**. If only Ready appears, the original worker supports a plain patient UID only. Verify that the script in the working directory is current before using flags. For an existing test appointment, stop the previous worker with Ctrl+C and run the command below in the worker directory. Use the Firestore appointment document ID. The worker looks up the patient and continues listening for that account.

```bash
node notification-worker.js --appointment BOOKING_ID --recover
```

Use `--recover` only for a missing confirmation after the patient enables Android push. It checks the current booking status and sends only to the patient. The same inbox entry prevents duplicate sends. Omit the flag for normal monitoring. A positive FCM count indicates acceptance by Firebase. Verify delivery on the phone.

Run the isolated tests with `node --test functions/test/notification-worker.test.js`.

<a id="firebase"></a>

## 🔥 Firebase setup

1. **Select the project.** Run `firebase use` and verify the target. When switching projects, regenerate the FlutterFire Android configuration for `com.medico.medico` and review the project ID in the [admin script](functions/scripts/grant-admin.js).
2. **Enable Email/Password authentication.** Create the default Firestore database. The app checks suspension and role access immediately after sign-in.
3. **Review access rules.** Compare [firestore.rules](firestore.rules) with existing documents before deployment. Profile-only rules block account routing, doctor search and booking.
4. **Private images on Spark.** Deploy the updated Firestore rules. New avatars and personal report attachments use separate owner-only Firestore documents. Legacy record attachments still use the original Storage bucket. Existing Storage avatars are not migrated automatically.
5. **Enable notifications.** Configure Cloud Messaging for Android and opt in under **Notifications** on each device. Review billing before enabling Storage, Functions and scheduled jobs.

<details>
<summary><strong>🔑 Integration settings and secrets</strong></summary>

| Service                                            | Configuration                                                                    |
| -------------------------------------------------- | -------------------------------------------------------------------------------- |
| [Agora video](functions/src/video.js)               | Match the Agora app ID to the certificate stored in `AGORA_APP_CERTIFICATE`.   |
| [Visit assistant](functions/src/visit-assistant.js) | Configure `OPENAI_API_KEY` on the backend. Optionally set `MEDICO_AI_MODEL`. |
| [Notifications](functions/src/notifications.js)     | Deploy the visit, message and application triggers and the scheduled reminder.   |

Keep local test secrets in the ignored `functions/.secret.local` file. Never commit private keys, signing credentials or patient data.

#### Android App Check rollout

1. Register `com.medico.medico` in [Firebase App Check](https://console.firebase.google.com/project/medico-34a64/appcheck) with Play Integrity and the release **certificate SHA-256** from the signing script. The APK file checksum is different.
2. For direct APK distribution only, disable the requirements for `PLAY_RECOGNIZED` and `LICENSED` and require device integrity. Revisit these choices if publishing on Google Play. Follow the [provider setup instructions](https://firebase.google.com/docs/app-check/android/play-integrity-provider).
3. Debug builds use the debug provider. Register each trusted device's debug token privately in Firebase. Keep tokens out of source control, shared logs and screenshots.
4. Keep enforcement off during rollout. Build a new signed APK, test sign-in, Firestore, uploads and callable functions on a physical device, and check verified requests in the console. Existing APKs need an update. Confirm all other clients using each service have App Check support before enforcing it.
5. Test Android API key restrictions separately using the package name and each supported signing certificate's **SHA-1**. Verify debug and release builds before changing the production key.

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

# Physical Android phone connected over USB (Windows)
powershell -ExecutionPolicy Bypass -File .\tool\run_local_video.ps1

# Restore forwarding after a USB reconnect without restarting the app
powershell -ExecutionPolicy Bypass -File .\tool\run_local_video.ps1 -CheckOnly

# Optional separate terminal while testing an already running Android app
powershell -ExecutionPolicy Bypass -File .\tool\run_local_video.ps1 -Watch
```

**Only Functions switches to the local emulator.** Authentication, Firestore and Storage still use the configured cloud project. Omitting `FUNCTIONS_HOST` uses deployed Functions.

</details>

<a id="structure"></a>

## 🗂️ Explore the codebase

Each screen lives in its own `snake_case_screen.dart` file under `lib/features/<feature>/screens/`. Shared widgets and services live in [lib/core](lib/core). Start with [main.dart](lib/main.dart) and [AuthGate](lib/features/auth/widgets/auth_gate.dart) to follow the sign-in flow.

| Area             | Source                                                                                                                                                                                            |
| ---------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 🔐 Accounts      | [Authentication](lib/features/auth) · [Patient profile](lib/features/patient)                                                                                                                      |
| 📅 Scheduling    | [Doctor directory](lib/features/doctor_directory) · [Booking screens](lib/features/appointments/screens) · [Appointment transactions](lib/features/appointments/services/appointment_service.dart) |
| 🏥 Clinic        | [Doctor dashboard](lib/features/doctor) · [Administration](lib/features/admin)                                                                                                                     |
| 💬 Consultations | [Chat](lib/features/chat) · [Video lobby and calls](lib/features/video_call)                                                                                                                       |
| 📋 Patient tools | [Records](lib/features/records) · [Notifications](lib/features/notifications) · [Visit assistant](lib/features/visit_assistant)                                                                    |
| ☁️ Backend     | [Cloud Functions](functions/src) · [Administrative scripts](functions/scripts)                                                                                                                     |
| 🧪 Verification  | [Flutter tests](test/features) · [Asset checks](test/core/medico_assets_test.dart) · [Backend tests](test/backend)                                                                                 |

<a id="tests"></a>

## 🧪 Testing

```powershell
dart format --output=none --set-exit-if-changed lib test
dart analyze lib test
flutter test
node --test test/backend/functions.test.cjs functions/test/notification-worker.test.js
firebase emulators:exec --only firestore --project demo-medico "node test/backend/firestore.integration.mjs && node tool/test_private_photos.cjs"
```

The [Firestore integration script](test/backend/firestore.integration.mjs) accepts only loopback emulator addresses. It checks account isolation, unauthorized publishing, booking consistency, approvals, chat permissions and cancellation.

<a id="device-checks"></a>

### Android device checklist

- [ ] Create a patient, verify email, sign out, sign back in and reopen the app to check session persistence.
- [ ] Submit a doctor application, approve it as an administrator and verify visibility in patient search. Set the fee and add a future slot.
- [ ] Try booking the same half-hour slot from two patient accounts. Only one reservation should succeed.
- [ ] Reject a request and confirm that the slot reopens. Reschedule another visit and check that the original slot is released only after the replacement succeeds.
- [ ] Confirm a visit and test messages, read receipts, camera and microphone on two devices.
- [ ] After the start time, issue a summary and verify that the patient can export it as a PDF.
- [ ] Confirm that unrelated accounts cannot open private records or messages. Test notification delivery and account suspension.
- [ ] With test data and consent, try the visit assistant with notes and a synthetic image. Verify the release uses the deployed function.
- [ ] Submit a support request, reply as administrator and verify the response from the original account.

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

<a id="android-release"></a>

### 🔐 Signed Android APK on Windows

Run the following in PowerShell from the project root for your first private release. If you already have a Medico release key, restore it first and omit `-CreateKey`.

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\build_release.ps1 -CreateKey
```

Back up `$HOME\.medico\medico-release.p12` and its password separately. Future builds use the same command without `-CreateKey`. The script checks the signature and prints the SHA-256 checksum of `build/app/outputs/flutter-apk/app-release.apk`. Keep signing credentials out of source control.

For a lower-memory build on an ARM64 phone, close unused emulators and run the following with your existing signing key.

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\build_release.ps1 -Arm64Only
```

This writes to the same APK path. Omit `-Arm64Only` for a multi-architecture APK.

### Install or verify on Android

Connect one unlocked phone with USB debugging authorized. The [installer](tool/install_android.ps1) discovers ADB from the Android SDK, preserves existing app data during normal updates and checks the device APK against the local file.

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\install_android.ps1
```

| Symptom                                | Action                                                                                    |
| -------------------------------------- | ----------------------------------------------------------------------------------------- |
| ADB missing from PATH                  | Check `sdk.dir` in `android/local.properties` and install Android SDK Platform-Tools. |
| Multiple phones                        | Append `-DeviceId SERIAL` using the serial from `flutter devices`.                    |
| `INSTALL_FAILED_USER_RESTRICTED`     | Approve the phone prompt or use the manual copy below.                                    |
| `INSTALL_FAILED_UPDATE_INCOMPATIBLE` | Use the original signing key. Removing an older debug build erases its local data.        |
| Architecture mismatch                  | Rebuild without `-Arm64Only`.                                                           |

For a manual install, run the first command, tap the copied APK in **Files → Downloads**, then run the second command. Verification expects the standalone release APK from this build.

```powershell
powershell -ExecutionPolicy Bypass -File .\tool\install_android.ps1 -CopyOnly
powershell -ExecutionPolicy Bypass -File .\tool\install_android.ps1 -VerifyOnly
```

The release uses a different signing key from debug builds. Android may require uninstalling the debug app first, which clears local data. Keep using the debug app for local Functions emulator demos. Release builds require a deployed backend for video tokens and cloud AI. Review privacy, retention, third-party processing and clinical workflows before using real patient information.

<p align="center">
  <img src="assets/images/medical-kit-3d.png" width="96" alt=""><br>
  <a href="#screens">Back to screens ↑</a>
</p>
