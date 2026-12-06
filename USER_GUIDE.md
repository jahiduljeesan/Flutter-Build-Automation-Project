# User Guide: Flutter APK to Firebase App Distribution

This guide explains how to set up the Windows build automation, connect a Flutter Android app to Firebase App Distribution, and publish a build with one command.

## What this automation does

From a registered Flutter project directory, `fba build "Release notes"`:

1. Detects which configured Flutter project contains the current directory.
2. Runs `flutter build apk --release` and checks that the APK is new and non-empty.
3. Uploads the release APK to Firebase App Distribution for that project's Firebase Android app.
4. Uses your text as release notes and invites the configured tester email addresses.

Before building, the command increments only the build number after `+` in `pubspec.yaml`; for example, `version: 1.0.0+2` becomes `version: 1.0.0+3`. The `1.0.0` version stays the same. The number is incremented even if the later build or upload fails.

The local APK is at `build\app\outputs\flutter-apk\app-release.apk`. This tool distributes Android APKs; it does not publish to Google Play and does not upload to Google Drive. Firebase CLI uploads require a Firebase App ID and an authenticated account with access to the Firebase project. See the [Firebase CLI distribution guide](https://firebase.google.com/docs/app-distribution/android/distribute-cli).

## Part 1: Prepare your computer

### 1. Install Flutter and Android build tools

Install Flutter and Android Studio (including Android SDK and command line tools) using the [Flutter Windows install guide](https://docs.flutter.dev/get-started/install/windows). Add Flutter's `bin` directory to your Windows `PATH`, close and reopen PowerShell, then check:

```powershell
flutter --version
flutter doctor
```

Resolve the Android toolchain issues reported by `flutter doctor` before building. You do not need a connected phone to build an APK.

### 2. Install Node.js and Firebase CLI

Install the current Node.js LTS release, then open a new PowerShell window and run:

```powershell
node --version
npm --version
npm install -g firebase-tools
firebase --version
```

If npm reports a permissions or PATH issue, follow its message, reopen PowerShell, and verify that `firebase --version` works. The Firebase CLI can also be installed as a standalone Windows binary; either way, the `firebase` command must be available on PATH.

### 3. Sign in to Firebase CLI

```powershell
firebase login
firebase projects:list
```

Complete the browser sign-in using the Google account that owns or has access to your Firebase project. If the login expires, run `firebase login` again.

## Part 2: Configure Firebase App Distribution

Do these steps for every Android app you want this automation to publish.

### 4. Create or select a Firebase project

Open the [Firebase Console](https://console.firebase.google.com/). Create a Firebase project or select an existing one. The account used by `firebase login` needs permission to distribute builds in it.

### 5. Register the Android app

In Firebase project settings, add an Android app. Use the exact Android application ID/package name from the Flutter project's Android Gradle configuration. Depending on the project, find it in `android/app/build.gradle` or `android/app/build.gradle.kts`, usually on the `applicationId` line. The value is case-sensitive and must match the app you build.

Firebase App Distribution's CLI flow needs the app registered in Firebase. You do not need to add Firebase SDK code to the Flutter app just to upload APKs. If the app already uses Firebase products, follow those products' setup instructions as well. Firebase warns that the registered Android package name cannot be changed later, so verify it before registering. See [Firebase's CLI setup requirements](https://firebase.google.com/docs/app-distribution/android/distribute-cli).

### 6. Copy the Firebase App ID

In Firebase Console, open **Project settings → General → Your apps**, select the Android app, and copy its **App ID**. It resembles:

```text
1:123456789012:android:abc123def4567890
```

This is the Firebase App ID, not the Android package name and not the Firebase project ID.

### 7. Prepare tester email addresses

Collect the email addresses for people who should receive each release. The automation passes these addresses to Firebase when distributing. Firebase sends new testers an invitation email; they must accept it before accessing releases. See [Firebase's tester setup guide](https://firebase.google.com/docs/app-distribution/get-set-up-as-a-tester).

Configure each project's tester email list in `config/projects.json` (Step 8). An empty list means the upload will not notify testers.

## Part 3: Configure this automation

### 8. Set project paths and Firebase App IDs

Open this automation folder's `config/projects.json`. Each object under `Projects` represents one Flutter project. Set:

- `Name`: a recognizable label.
- `Path`: the full Windows path to the Flutter project root; that folder must contain `pubspec.yaml`.
- `FirebaseAppId`: the matching Android app's Firebase App ID from Step 6.

For example:

```json
{
  "Projects": [
    {
      "Name": "My Flutter App",
      "Path": "C:\\Users\\hp\\source\\my_flutter_app",
      "FirebaseAppId": "1:123456789012:android:abc123def4567890",
      "Testers": ["tester@example.com", "another@example.com"]
    }
  ]
}
```

In JSON, Windows path separators must be doubled (`\\`). Keep the braces, quotes, and commas valid. For a single app, remove or replace the sample entries so their paths and placeholder IDs do not get mistaken for real configuration. If you distribute multiple apps, give each project its own correct Firebase App ID. The automation selects the longest matching project path when projects are nested.

Set per-project `Testers` to an array of email addresses. It can be empty, but an empty list means no invitations are sent. For example:

```json
"Testers": ["tester@example.com", "another@example.com"],
```

The Firebase CLI sends invitations to the configured email addresses. If the list is empty, the upload succeeds without sending invitations. Avoid putting passwords or service-account keys in this JSON file.

### 9. Configure Android release signing

The upload command only distributes a successful **release** APK. Release builds should use the same Android signing key as previously distributed versions, so testers can install updates over the existing app. A debug-signed APK or a changed signing certificate can prevent upgrade installation. See [Firebase signing considerations and troubleshooting](https://firebase.google.com/docs/app-distribution/troubleshooting?platform=android).

If your Flutter project already builds a release APK successfully, keep its signing setup. Otherwise, configure release signing by following Flutter's [Android deployment and signing guide](https://docs.flutter.dev/deployment/android). Keep keystore files and passwords private; do not commit them to a public repository. You can check the release build before using automation:

```powershell
Set-Location "C:\path\to\your\flutter_project"
flutter build apk --release
```

The output should be `build\app\outputs\flutter-apk\app-release.apk`.

## Part 4: Install the short command

### 10. Register `fba` in PowerShell

In PowerShell, switch to the BuildAutomation directory and run the installer:

```powershell
Set-Location "C:\Users\hp\Desktop\BuildAutomation"
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

If you use PowerShell 7, run the installer from PowerShell 7 instead:

```powershell
pwsh -NoProfile -File .\install.ps1
```

The installer adds a function to that PowerShell version's current-user profile. Restart that same PowerShell version and confirm it is available:

```powershell
Get-Command fba
```

If the automation folder is moved later, run `install.ps1` again from its new location.

## Part 5: Build and upload

### 11. Run from inside the Flutter project

Change directory to the project root or any folder beneath it, then run:

```powershell
Set-Location "C:\path\to\your\flutter_project"
fba build "Added login and fixed profile screen"
```

The message becomes the release notes shown to testers. If you omit the message, the script generates a timestamped note:

```powershell
fba build
```

`fba build ""` also uses a timestamped note.

You can also skip installing the PowerShell profile function and call the script by full path:

```powershell
& "C:\Users\hp\Desktop\BuildAutomation\firebasebuild.ps1" "Release notes"
```

The command prints the selected project, build result, APK path, Firebase App ID, and Firebase CLI output. A successful Firebase CLI run completes the distribution; check the Firebase App Distribution page for the release and its tester links.

### 12. Build locally without uploading

To build a local APK only, run the included `apkbuild.ps1` from a registered project directory:

```powershell
& "C:\Users\hp\Desktop\BuildAutomation\apkbuild.ps1" "Local build check"
```

This command does not upload to Firebase. It may attempt a debug build as a fallback for local output. `fba build` never uploads that fallback: it stops unless it has a fresh release APK.

## Part 6: What testers do

For a first release, Firebase emails invited testers instructions to accept the invitation and install the App Tester app or use the tester web flow. Testers should accept the invitation with the account they will use to access the release. On later releases, Firebase notifies invited testers that a new build is available. You can monitor invitations and downloads in Firebase Console. For help, use the [tester setup guide](https://firebase.google.com/docs/app-distribution/get-set-up-as-a-tester).

## Troubleshooting

| Message or symptom | What to check |
| --- | --- |
| Project is not registered / unknown project | Run inside the Flutter project tree. Add its root path to `Projects` in `config/projects.json`. |
| No `pubspec.yaml` | Set `Path` to the actual Flutter project root, not a parent folder or `android` subfolder. |
| Firebase App ID placeholder error | Replace `1:YOUR_PROJECT_NUMBER:android:YOUR_APP_ID` with the exact Android Firebase App ID. |
| `firebase` command not found | Install Firebase CLI, reopen PowerShell, and verify `firebase --version`. |
| Login, app, or permission error | Run `firebase login`, check `firebase projects:list`, confirm the right Google account, and verify its Firebase project permissions and App ID. |
| Release build fails | Run `flutter doctor`, then `flutter build apk --release` manually in the app root and resolve the Gradle/signing error. No Firebase upload happens if release build fails. |
| APK cannot replace the install on a tester's phone | Confirm the APK is signed with the same certificate as the installed version and that its Android application ID is the same. |
| Tester did not receive access | Check the project's `Testers` email array, Firebase invitation status, and whether the tester accepted the invitation. |
| PowerShell says `fba` is unknown | Rerun `install.ps1` in the same PowerShell version, then restart it; Windows PowerShell and PowerShell 7 have separate profiles. |
| Need more CLI detail | Run the Firebase command's `--help`, or reproduce using the `firebase appdistribution:distribute` command from the Firebase docs. |

Build logs are written under `logs\automation.log` in this automation folder. The log is for local troubleshooting; review it before sharing because it can include local paths and error details.

## Checklist for each release

- [ ] I am in the intended registered Flutter project.
- [ ] Its Firebase App ID in `config/projects.json` is correct.
- [ ] The Android release signing configuration is valid and uses the expected key.
- [ ] Firebase CLI is logged in to an account with access.
- [ ] My release notes are ready.
- [ ] I ran `fba build "Release notes"` and checked the Firebase App Distribution console.
