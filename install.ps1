[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$profilePath = $PROFILE
$profileDirectory = Split-Path -Parent $profilePath
if (-not (Test-Path -LiteralPath $profileDirectory)) { New-Item -ItemType Directory -Path $profileDirectory -Force | Out-Null }
if (-not (Test-Path -LiteralPath $profilePath)) { New-Item -ItemType File -Path $profilePath -Force | Out-Null }
$marker = '# >>> Flutter APK Automation >>>'
$existing = Get-Content -LiteralPath $profilePath -Raw -ErrorAction SilentlyContinue
if ($existing -and $existing.Contains($marker)) {
    $existing = [regex]::Replace($existing, '(?s)\r?\n# >>> Flutter APK Automation >>>.*?# <<< Flutter APK Automation <<<\r?\n?', [Environment]::NewLine)
    Set-Content -LiteralPath $profilePath -Value $existing -Encoding UTF8
}
$escapedRoot = $root.Replace("'", "''")
$lines = @(
    '',
    $marker,
    ('$script:FlutterApkAutomationRoot = ''' + $escapedRoot + ''''),
    'function fba {',
    '    param([Parameter(Position=0)][string]$Action = ''build'', [Parameter(Position=1, ValueFromRemainingArguments=$true)][string[]]$Message)',
    '    if ($Action -ne ''build'') { throw ''Usage: fba build [release notes]'' }',
    '    & (Join-Path $script:FlutterApkAutomationRoot ''firebasebuild.ps1'') @Message',
    '}',
    '# <<< Flutter APK Automation <<<'
)
Add-Content -LiteralPath $profilePath -Value ($lines -join [Environment]::NewLine) -Encoding UTF8
Write-Host "Registered fba in: $profilePath" -ForegroundColor Green
Write-Host 'Close and reopen PowerShell, then run fba build "Release notes".'
