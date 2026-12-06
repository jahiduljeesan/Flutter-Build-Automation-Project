Set-StrictMode -Version Latest
function Write-Section([string] $Text) {
    Write-Host ''; Write-Host '=========================================' -ForegroundColor DarkCyan
    Write-Host (" " + $Text) -ForegroundColor Cyan
    Write-Host '=========================================' -ForegroundColor DarkCyan
}
function Write-Step([string] $Text) { Write-Host ''; Write-Host ("[" + $Text + "]") -ForegroundColor Cyan }
function Write-Ok([string] $Text) { Write-Host ("  " + $Text) -ForegroundColor Green }
function Write-Warn([string] $Text) { Write-Host ("  " + $Text) -ForegroundColor Yellow }
function Write-Fail([string] $Text) { Write-Host ("  ERROR: " + $Text) -ForegroundColor Red }
function Get-AutomationConfig {
    $path = Join-Path $script:AutomationRoot 'config\projects.json'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "Configuration file not found: $path" }
    try { $config = Get-Content -LiteralPath $path -Raw | ConvertFrom-Json } catch { throw "Could not parse $path. $($_.Exception.Message)" }
    if (-not $config.Projects -or @($config.Projects).Count -eq 0) { throw 'No registered projects are configured.' }
    return $config
}
function Get-NormalizedPath([string] $Path) {
    try { return [IO.Path]::GetFullPath($Path).TrimEnd('\') } catch { throw "Invalid project path '$Path'. $($_.Exception.Message)" }
}
function Find-RegisteredProject([object] $Config, [string] $StartPath) {
    $current = Get-NormalizedPath $StartPath
    $matches = @()
    foreach ($entry in @($Config.Projects)) {
        if (-not $entry.Name -or -not $entry.Path) { continue }
        $root = Get-NormalizedPath ([string]$entry.Path)
        if ($current.Equals($root, [StringComparison]::OrdinalIgnoreCase) -or $current.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) { $matches += [pscustomobject]@{ Entry = $entry; Root = $root; Length = $root.Length } }
    }
    if ($matches.Count -eq 0) { throw "This directory is not inside a registered Flutter project: $current. Add its root path to config\projects.json." }
    $selected = $matches | Sort-Object Length -Descending | Select-Object -First 1
    if (-not (Test-Path -LiteralPath (Join-Path $selected.Root 'pubspec.yaml') -PathType Leaf)) { throw "Configured project '$($selected.Entry.Name)' has no pubspec.yaml at $($selected.Root)." }
    return [pscustomobject]@{
        Name = [string]$selected.Entry.Name
        Root = $selected.Root
        FirebaseAppId = [string]$selected.Entry.FirebaseAppId
        Testers = @($selected.Entry.Testers)
    }
}
function Write-Log([string] $Message) {
    try {
        $directory = Join-Path $script:AutomationRoot 'logs'
        if (-not (Test-Path -LiteralPath $directory)) { New-Item -ItemType Directory -Path $directory -Force | Out-Null }
        Add-Content -LiteralPath (Join-Path $directory 'automation.log') -Value ('{0:u} {1}' -f [DateTime]::UtcNow, $Message) -Encoding UTF8
    } catch { Write-Warn "Could not write log: $($_.Exception.Message)" }
}
function Get-FileStamp([string] $Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    $item = Get-Item -LiteralPath $Path
    if ($item.Length -le 0) { return $null }
    return [pscustomobject]@{ Length = $item.Length; Modified = $item.LastWriteTimeUtc }
}
function Increment-PubspecBuildNumber([string] $ProjectRoot) {
    $path = Join-Path $ProjectRoot 'pubspec.yaml'
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) { throw "pubspec.yaml not found at $ProjectRoot." }
    $content = [IO.File]::ReadAllText($path)
    $pattern = '(?m)^([ \t]*version:[ \t]*)(\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?)\+(\d+)([ \t]*(?:#.*)?)\r?$'
    $matches = [regex]::Matches($content, $pattern)
    if ($matches.Count -ne 1) { throw 'Could not find exactly one plain version entry like "version: 1.0.0+2" in pubspec.yaml. Fix its format before building.' }
    $match = $matches[0]
    $buildNumber = [int64]::Parse($match.Groups[3].Value)
    if ($buildNumber -ge 2147483647) { throw 'The pubspec build number has reached the Android versionCode limit.' }
    $nextVersion = $match.Groups[1].Value + $match.Groups[2].Value + '+' + ($buildNumber + 1) + $match.Groups[4].Value
    $updated = $content.Substring(0, $match.Index) + $nextVersion + $content.Substring($match.Index + $match.Length)
    [IO.File]::WriteAllText($path, $updated, (New-Object System.Text.UTF8Encoding($false)))
    return [pscustomobject]@{ Previous = $match.Groups[2].Value + '+' + $buildNumber; Current = $match.Groups[2].Value + '+' + ($buildNumber + 1); Path = $path }
}
