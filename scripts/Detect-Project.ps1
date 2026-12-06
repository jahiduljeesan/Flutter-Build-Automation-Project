function Get-CurrentFlutterProject {
    param([Parameter(Mandatory=$true)][object] $Config)
    return Find-RegisteredProject -Config $Config -StartPath (Get-Location).Path
}
