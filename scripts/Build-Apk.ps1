function Invoke-FlutterApkBuild {
    param([Parameter(Mandatory=$true)][object] $Project)
    $flutter = Get-Command flutter -ErrorAction SilentlyContinue
    if (-not $flutter) { throw 'Flutter was not found in PATH. Install Flutter, add its bin directory to PATH, and restart PowerShell.' }
    $release = Join-Path $Project.Root 'build\app\outputs\flutter-apk\app-release.apk'
    $debug = Join-Path $Project.Root 'build\app\outputs\flutter-apk\app-debug.apk'
    $started = [DateTime]::UtcNow
    Write-Step '2/5 Running Flutter release build...'
    Push-Location -LiteralPath $Project.Root
    try { & $flutter.Source build apk --release | Out-Host; $releaseCode = $LASTEXITCODE } finally { Pop-Location }
    $releaseStamp = Get-FileStamp $release
    if ($releaseCode -eq 0 -and $releaseStamp -and $releaseStamp.Modified -ge $started.AddSeconds(-2)) {
        Write-Ok 'Release APK generated successfully.'
        return [pscustomobject]@{ Path = $release; Type = 'RELEASE'; Fresh = $true }
    }
    if ($releaseCode -eq 0) { Write-Warn 'Release build exited successfully but did not produce a fresh, non-empty release APK.' }
    else { Write-Warn "Release build failed with exit code $releaseCode. Trying a fresh debug build as the safe fallback." }
    $debugStarted = [DateTime]::UtcNow
    Push-Location -LiteralPath $Project.Root
    try { & $flutter.Source build apk --debug | Out-Host; $debugCode = $LASTEXITCODE } finally { Pop-Location }
    $debugStamp = Get-FileStamp $debug
    if ($debugCode -eq 0 -and $debugStamp -and $debugStamp.Modified -ge $debugStarted.AddSeconds(-2)) {
        Write-Ok 'Fresh debug APK generated successfully.'
        return [pscustomobject]@{ Path = $debug; Type = 'DEBUG'; Fresh = $true }
    }
    throw "No fresh APK was generated. Release exit code: $releaseCode; debug fallback exit code: $debugCode. Existing APKs were not selected."
}
