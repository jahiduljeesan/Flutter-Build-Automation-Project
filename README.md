# Flutter Firebase App Distribution Automation

Build a signed Flutter release APK and upload it to Firebase App Distribution with one PowerShell command. Google Drive and rclone are no longer used.

## One-time setup

1. Install Flutter, Node.js/npm, and Firebase CLI. In PowerShell:

   ```powershell
   npm install -g firebase-tools
   firebase login
   firebase projects:list
   ```

2. In Firebase Console, create/register the Android app with the same package name as the Flutter app and enable App Distribution.
3. Copy that Android app's Firebase App ID from Project settings > General > Your apps. It looks like `1:1234567890:android:abcdef123456`.
4. Edit `config/projects.json`: for each Flutter project, set `FirebaseAppId`; set `Path` to its folder containing `pubspec.yaml`. Put the invitation email addresses in that project's `Testers` array. The array can be empty, but then the upload will not send invitations.
5. Ensure the Android release build is signed with the intended release key. Firebase App Distribution accepts signed APKs; do not distribute a debug APK accidentally.

## Run

Open PowerShell anywhere inside a registered Flutter project:

```powershell
fba build "Added login feature"
```

The command increments the `+buildNumber` in that project's `pubspec.yaml` (for example, `1.0.0+2` becomes `1.0.0+3`), builds `flutter build apk --release`, and uploads the fresh APK. The semantic version (`1.0.0`) is unchanged. The message is used as Firebase release notes; no message or an empty message produces a timestamped note. The configured tester email addresses receive invitations. The build number increments before the build, so it remains incremented even if a later build or upload step fails.

To install `fba` as a PowerShell profile command, run once from this folder:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

Restart PowerShell, `cd` into your Flutter project, then use `fba build "Release notes"`. `fba build` and `fba build ""` both use a timestamped release note.

You can also invoke the script without installing the profile function:

```powershell
C:\Users\hp\Desktop\BuildAutomation\firebasebuild.ps1 "Release notes"
```

Firebase CLI authentication uses the account from `firebase login`. When expired, run `firebase login` again. For CI, use a service account with the Firebase App Distribution Admin role and Application Default Credentials.

## Troubleshooting

- `FirebaseAppId` error: copy the exact Android Firebase App ID into the matching project entry.
- App not found or permission denied: confirm the app ID, Firebase project, and signed-in account access.
- No tester receives the invite: configure the project's `Testers` email array in `config/projects.json`; verify spelling and that testers accepted Firebase's invitation.
- Signing/build failure: configure the Flutter Android release signing and rerun `flutter build apk --release` manually to inspect Gradle output.
