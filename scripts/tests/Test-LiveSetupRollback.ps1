<#
.SYNOPSIS
    Tests transactional rollback of Live Setup configuration restores.
.DESCRIPTION
    Creates an isolated backup and injects a deterministic exception into a
    temporary copy of Restore-LiveSetup.ps1 after the second original directory
    has been moved, but before its replacement is installed. Verifies both
    components, archive integrity, cleanup and a subsequent regular restore.
.PARAMETER KeepArtifacts
    Retains the isolated test workspace even on success. Failed tests always
    retain their workspace for diagnosis.
.EXAMPLE
    .\scripts\tests\Test-LiveSetupRollback.ps1
.OUTPUTS
    System.Int32. Returns 0 on success; throws on failure.
.NOTES
    Version 1.0.0. Requires the maintenance scripts in the same repository.
#>
[CmdletBinding()]
[OutputType([int])]
param([switch]$KeepArtifacts)
$ErrorActionPreference = 'Stop'

function Assert-Test([bool]$Condition, [string]$Id, [string]$Description) {
    if (-not $Condition) { throw "FAILED: ${Id} - $Description" }
    Write-Host "PASS: ${Id} - $Description"
}

function Get-TreeSnapshot([string]$Path) {
    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "Missing test directory: $Path"
    }
    $Prefix = $Path.TrimEnd([IO.Path]::DirectorySeparatorChar) + [IO.Path]::DirectorySeparatorChar
    $Entries = @(Get-ChildItem -LiteralPath $Path -Force -Recurse | ForEach-Object {
        $Relative = $_.FullName.Substring($Prefix.Length)
        if ($_.PSIsContainer) { "D|$Relative" }
        else { "F|$Relative|$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)" }
    } | Sort-Object -CaseSensitive)
    return (ConvertTo-Json -Compress -InputObject $Entries)
}

function Get-ArchiveSnapshot([string]$Path) {
    return ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash + ':' +
        (Get-FileHash -LiteralPath "$Path.sha256" -Algorithm SHA256).Hash)
}

$Maintenance = Join-Path (Split-Path -Parent $PSScriptRoot) 'maintenance'
$Root = Join-Path ([IO.Path]::GetTempPath()) ('LiveSetup-Rollback-Test-' + [guid]::NewGuid().ToString('N'))
$Succeeded = $false
try {
    $null = New-Item -ItemType Directory -Path $Root
    Write-Host "Test workspace: $Root"
    $Sources = Join-Path $Root 'Sources'
    $Backups = Join-Path $Root 'Backups'
    $Scripts = Join-Path $Root 'Scripts'
    $Config = Join-Path $Root 'inventory.json'
    $null = New-Item -ItemType Directory -Path $Sources, $Backups, $Scripts
    $A = Join-Path $Sources 'Mobius'
    $B = Join-Path $Sources 'ElementSessions'
    foreach ($Path in @($A, $B)) {
        $null = New-Item -ItemType Directory -Path $Path
        $null = New-Item -ItemType Directory -Path (Join-Path $Path 'nested')
        Set-Content -LiteralPath (Join-Path $Path 'config.txt') -Value 'backup state'
        [IO.File]::WriteAllBytes((Join-Path $Path 'nested/data.bin'), [byte[]](0, 1, 255, 42))
    }
    @{ components = @(@{ id = 'Mobius'; path = $A }, @{ id = 'ElementSessions'; path = $B }) } |
        ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $Config -Encoding UTF8
    foreach ($Name in @('Backup-LiveSetup.ps1', 'Restore-LiveSetup.ps1', 'LiveSetup.Backup.Common.ps1')) {
        Copy-Item -LiteralPath (Join-Path $Maintenance $Name) -Destination $Scripts
    }
    $BackupScript = Join-Path $Scripts 'Backup-LiveSetup.ps1'
    $RestoreScript = Join-Path $Scripts 'Restore-LiveSetup.ps1'
    $FaultScript = Join-Path $Scripts 'Restore-LiveSetup.Fault.ps1'
    $BackupA = Get-TreeSnapshot $A
    $BackupB = Get-TreeSnapshot $B
    $Code = & $BackupScript -Configuration $Config -BackupRoot $Backups
    if ($Code -ne 0) { throw 'Fixture backup failed.' }
    $Archives = @(Get-ChildItem -LiteralPath $Backups -Filter '*.zip' -File)
    if ($Archives.Count -ne 1) { throw 'Expected exactly one fixture archive.' }
    $Archive = $Archives[0].FullName
    $ArchiveBefore = Get-ArchiveSnapshot $Archive
    foreach ($Path in @($A, $B)) {
        Set-Content -LiteralPath (Join-Path $Path 'config.txt') -Value 'current state before restore'
        Remove-Item -LiteralPath (Join-Path $Path 'nested/data.bin')
        Set-Content -LiteralPath (Join-Path $Path 'local-only.txt') -Value 'must survive rollback'
        $null = New-Item -ItemType Directory -Path (Join-Path $Path 'empty-local')
    }
    $BeforeA = Get-TreeSnapshot $A
    $BeforeB = Get-TreeSnapshot $B
    $BeforeTree = Get-TreeSnapshot $Sources
    Assert-Test (($BeforeA -cne $BackupA) -and ($BeforeB -cne $BackupB)) 'B.11.1' 'Distinct pre-restore state captured'

    # Fail closed if the production implementation no longer matches this anchor.
    $Source = Get-Content -LiteralPath $RestoreScript -Raw
    $Anchor = '[IO.Directory]::Move($New, $Item.Path); $Change.Installed = $true'
    if ([regex]::Matches($Source, [regex]::Escape($Anchor)).Count -ne 1) {
        throw 'Fault injection anchor changed; review the test against the current restore implementation.'
    }
    $Marker = 'B11-INJECTED-FAILURE'
    $Injection = @'
if ($Item.Id -eq 'ElementSessions') {
    if ($Changes.Count -ne 2 -or -not $Changes[0].Installed -or -not $Changes[0].Moved -or -not $Change.Moved -or $Change.Installed -or (Test-Path -LiteralPath $Item.Path) -or -not (Test-Path -LiteralPath $Change.Old) -or -not (Test-Path -LiteralPath $Change.New)) {
        throw 'B11-INJECTION-PRECONDITION-FAILED'
    }
    throw 'B11-INJECTED-FAILURE'
}
'@
    $Source.Replace($Anchor, ($Injection + "`n" + $Anchor)) | Set-Content -LiteralPath $FaultScript -Encoding UTF8
    $Caught = $false
    $RollbackWarnings = @()
    try {
        $null = & $FaultScript -Archive $Archive -Configuration $Config -Confirm:$false -WarningVariable +RollbackWarnings
    }
    catch {
        if ($_.Exception.Message -cne $Marker) { throw }
        $Caught = $true
    }
    Assert-Test $Caught 'B.11.2' 'Expected injected exception propagated'
    Assert-Test (($RollbackWarnings.Count -eq 0) -and (Test-Path -LiteralPath $A -PathType Container) -and (Test-Path -LiteralPath $B -PathType Container)) 'B.11.3' 'Both active directories returned; no rollback warnings'
    Assert-Test (((Get-TreeSnapshot $A) -ceq $BeforeA) -and ((Get-TreeSnapshot $B) -ceq $BeforeB)) 'B.11.4' 'Both original trees and file hashes restored'
    Assert-Test ((Get-TreeSnapshot $Sources) -ceq $BeforeTree) 'B.11.5' 'No leftover restore or rollback directories; original structure intact'
    Assert-Test ((Get-ArchiveSnapshot $Archive) -ceq $ArchiveBefore) 'B.11.6' 'Archive and checksum file unchanged'
    $Code = & $RestoreScript -Archive $Archive -Configuration $Config -Confirm:$false
    Assert-Test (($Code -eq 0) -and ((Get-TreeSnapshot $A) -ceq $BackupA) -and ((Get-TreeSnapshot $B) -ceq $BackupB) -and ((Get-ArchiveSnapshot $Archive) -ceq $ArchiveBefore)) 'B.11.7' 'Regular restore succeeds after rollback'
    $Succeeded = $true
}
finally {
    if ($Succeeded -and -not $KeepArtifacts) {
        Remove-Item -LiteralPath $Root -Recurse -Force
    } else {
        Write-Host "Test artifacts retained: $Root"
    }
}
Write-Host 'PASS: B.11 - Rollback regression test completed.'
return 0
