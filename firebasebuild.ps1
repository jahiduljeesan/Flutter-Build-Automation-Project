[CmdletBinding()]
param([Parameter(Position=0, ValueFromRemainingArguments=$true)][string[]] $Message)
$ErrorActionPreference = 'Stop'
$script:AutomationRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $script:AutomationRoot 'scripts\Common.ps1')
. (Join-Path $script:AutomationRoot 'scripts\Detect-Project.ps1')
. (Join-Path $script:AutomationRoot 'scripts\Build-Apk.ps1')
try {
    $text = $Message -join ' '
    if ([string]::IsNullOrWhiteSpace($text)) { $text = 'Build ' + (Get-Date -Format 'yyyy-MM-dd HH:mm') }
    Write-Section 'FLUTTER BUILD AND FIREBASE DISTRIBUTION'
    $config = Get-AutomationConfig
    Write-Step '1/3 Detecting Flutter project...'
    $project = Get-CurrentFlutterProject -Config $config
    $firebaseAppId = [string]$project.FirebaseAppId
    if ([string]::IsNullOrWhiteSpace($firebaseAppId) -or $firebaseAppId -match '^1:YOUR_') {
        throw "Set FirebaseAppId for '$($project.Name)' in config\projects.json. Find it in Firebase Console > Project settings > General > Your apps."
    }
    $firebase = Get-Command firebase -ErrorAction SilentlyContinue
    if (-not $firebase) { throw 'Firebase CLI was not found in PATH. Install it with: npm install -g firebase-tools' }
    $testerEmails = @($project.Testers | ForEach-Object { [string]$_ } | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
    if ($testerEmails.Count -eq 0) {
        Write-Warn "No tester emails are configured for '$($project.Name)'; Firebase will upload the release without sending invitations."
    }
    $version = Increment-PubspecBuildNumber -ProjectRoot $project.Root
    Write-Host ("Version      : " + $version.Previous + ' -> ' + $version.Current)
    $apk = Invoke-FlutterApkBuild -Project $project
    if ($apk.Type -ne 'RELEASE') { throw 'Firebase distribution requires the release APK. The release build did not succeed; no upload was made.' }
    $firebaseArgs = @('appdistribution:distribute', $apk.Path, '--app', $firebaseAppId, '--release-notes', $text)
    if ($testerEmails.Count -gt 0) { $firebaseArgs += @('--testers', ($testerEmails -join ',')) }
    Write-Step '3/3 Uploading release APK to Firebase App Distribution...'
    & $firebase.Source @firebaseArgs
    if ($LASTEXITCODE -ne 0) {
        throw "Firebase distribution to tester emails failed with exit code $LASTEXITCODE. The release may already have uploaded, but testers were not granted access. Check the Testers email addresses, confirm App Distribution is onboarded for this Firebase app, and verify this account can distribute releases."
    }
    Write-Section 'BUILD AND FIREBASE UPLOAD SUCCESSFUL'
    Write-Host ("Project      : " + $project.Name)
    Write-Host ("APK          : " + $apk.Path)
    Write-Host ("Firebase App : " + $firebaseAppId)
    Write-Host ("Release notes: " + $text)
} catch {
    Write-Fail $_.Exception.Message
    Write-Log ("firebasebuild failed: " + $_.Exception.Message)
    exit 1
}
