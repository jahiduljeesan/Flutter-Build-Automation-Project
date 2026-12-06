[CmdletBinding()]
param([Parameter(Position=0, Mandatory=$true, ValueFromRemainingArguments=$true)][string[]] $Message)
$ErrorActionPreference = 'Stop'
$script:AutomationRoot = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $script:AutomationRoot 'scripts\Common.ps1')
. (Join-Path $script:AutomationRoot 'scripts\Detect-Project.ps1')
. (Join-Path $script:AutomationRoot 'scripts\Build-Apk.ps1')
try {
    $text = $Message -join ' '
    if ([string]::IsNullOrWhiteSpace($text)) { throw 'Provide a short update message, for example: apkbuild "Added login feature".' }
    Write-Section 'FLUTTER APK AUTOMATION'
    $config = Get-AutomationConfig
    Write-Step '1/5 Detecting Flutter project...'
    $project = Get-CurrentFlutterProject -Config $config
    Write-Host ("Project      : " + $project.Name)
    Write-Host ("Message      : " + $text)
    $apk = Invoke-FlutterApkBuild -Project $project
    Write-Section 'BUILD SUCCESSFUL'
    Write-Host ("APK Type     : " + $apk.Type)
    Write-Host ("APK Path     : " + $apk.Path)
    Write-Host 'Firebase     : Not modified'
} catch {
    Write-Fail $_.Exception.Message
    Write-Log ("apkbuild failed: " + $_.Exception.Message)
    exit 1
}
