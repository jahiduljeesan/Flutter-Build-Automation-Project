# Flutter APK → Firebase App Distribution

Build a signed Android release APK and send it to Firebase App Distribution with one PowerShell command. This tool is for **Windows and Flutter Android projects**.

> **Already set up?** Open PowerShell in your Flutter project and run `fba build "Release notes"`.

## What it does

`fba build` detects the configured Flutter project, increments the build number in `pubspec.yaml`, builds a release APK, and uploads it to Firebase App Distribution. Firebase sends invitations to the configured testers.

The semantic version stays the same (`1.0.0+2` becomes `1.0.0+3`). The build number is incremented before building, so it remains incremented if the build or upload fails. The APK is saved at `build\app\outputs\flutter-apk\app-release.apk`.

## Requirements

- Windows with PowerShell
- Flutter and Android build tools installed; `flutter doctor` should report a working Android toolchain
- Node.js/npm and Firebase CLI (`firebase` available on `PATH`)
- A Firebase project with the Android app registered and App Distribution enabled
- Android release signing configured in your Flutter project

## Install and configure

### 1. Install Firebase CLI and sign in

Install [Node.js](https://nodejs.org/), then run in PowerShell:

```powershell
npm install -g firebase-tools
firebase login
firebase projects:list
```

Install Flutter and Android tools using the [Flutter Windows setup guide](https://docs.flutter.dev/get-started/install/windows). Check the setup with `flutter doctor`.

### 2. Register your Android app with Firebase

In the [Firebase Console](https://console.firebase.google.com/), select or create a project, register the Android app using the exact application ID from your Flutter project, and enable App Distribution. Copy the app's **Firebase App ID** from **Project settings → General → Your apps**. It looks like `1:123456789012:android:abc123def456`.

### 3. Add your Flutter project to the config

Edit `config/projects.json`. Add one entry per app and replace the sample values with your own:

```json
{
  "Projects": [
    {
      "Name": "My Flutter App",
      "Path": "C:\\Users\\me\\source\\my_flutter_app",
      "FirebaseAppId": "1:123456789012:android:abc123def456",
      "Testers": ["tester@example.com"]
    }
  ]
}
```

`Path` must point to the Flutter project root—the folder containing `pubspec.yaml`. Escape Windows path separators as `\\`. Use an empty list (`"Testers": []`) to upload without sending tester invitations. Do not put passwords or service account keys in this file.

### 4. Install the `fba` command

From the BuildAutomation folder, run:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

Restart PowerShell after installation. The command is added to the profile for the PowerShell version you used; if you use PowerShell 7, run the installer from `pwsh` instead.

## Build and distribute

In PowerShell, change to your Flutter project folder (or one of its subfolders) and run:

```powershell
cd "C:\path\to\your\flutter_project"
fba build "Added login and fixed profile screen"
```

The quoted text becomes the release notes. If omitted, a timestamped note is used:

```powershell
fba build
```

To build a local APK without uploading it, run `apkbuild.ps1` from a configured Flutter project:

```powershell
& "C:\path\to\BuildAutomation\apkbuild.ps1" "Local build check"
```

## Troubleshooting

| Problem | Try this |
| --- | --- |
| Project is not registered | Add its Flutter root folder to `config/projects.json`; run the command inside that folder tree. |
| `firebase` is not found | Install Firebase CLI, reopen PowerShell, and check `firebase --version`. |
| Login or permission error | Run `firebase login` and confirm the signed-in account can distribute to the Firebase project. |
| Release build fails | Run `flutter doctor`, then `flutter build apk --release` in the app folder to inspect the Android signing or Gradle error. |
| Tester did not get an invite | Check the `Testers` list, the Firebase invitation status, and the tester's email address. |
| `fba` is not recognized | Run `install.ps1` again in the same PowerShell version and restart that shell. Windows PowerShell and PowerShell 7 use separate profiles. |

Build logs are written to `logs/automation.log`. Review them before sharing because they can contain local paths and error details.

For the full setup walkthrough, Firebase signing details, tester instructions, and more troubleshooting, see the [User Guide](USER_GUIDE.md).
