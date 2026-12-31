<#
.SYNOPSIS
    Creates a verified configuration backup for one Live Setup computer.
.PARAMETER Configuration
    JSON inventory containing component IDs and absolute local directory paths.
.PARAMETER BackupRoot
    Destination directory outside all source directories.
.EXAMPLE
    .\Backup-LiveSetup.ps1 -Configuration C:\Private\music.json -BackupRoot D:\Backups
.OUTPUTS
    System.Int32. Returns 0 on success; throws on failure.
.NOTES
    Target: Windows PowerShell 5.1 and PowerShell 7. Close all applications first.
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Configuration,
      [Parameter(Mandatory)][string]$BackupRoot)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/LiveSetup.Backup.Common.ps1"
function Backup-LiveSetup {
  [CmdletBinding()]
  [OutputType([int])]
  param([string]$Configuration,[string]$BackupRoot)
  $Inventory = Read-LiveSetupInventory $Configuration
  $Root = [IO.Path]::GetFullPath($BackupRoot)
  foreach ($Item in $Inventory) {
    if ((Test-PathOverlap $Root $Item.Path)) { throw 'Backup root overlaps a source.' }
    Assert-PlainDirectory $Item.Path
  }
  $null = New-Item -ItemType Directory -Force -Path $Root
  $Name = 'LiveSetup_{0}_{1}' -f (Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'), ([guid]::NewGuid().ToString('N'))
  $Stage = Join-Path $Root "$Name.stage"
  $Archive = Join-Path $Root "$Name.zip"
  try {
    $null = New-Item -ItemType Directory -Path $Stage
    $Payload = Join-Path $Stage 'components'
    $null = New-Item -ItemType Directory -Path $Payload
    foreach ($Item in $Inventory) {
      $Target = Join-Path $Payload $Item.Id
      Copy-PlainDirectory $Item.Path $Target
    }
    $Manifest = [ordered]@{ schemaVersion = 1; createdAt = [DateTimeOffset]::UtcNow.ToString('o'); computer = [Environment]::MachineName; components = @($Inventory | ForEach-Object { $_.Id }) }
    $Manifest | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Stage 'manifest.json') -Encoding UTF8
    [IO.Compression.ZipFile]::CreateFromDirectory($Stage,$Archive)
    $Hash = (Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash.ToLowerInvariant()
    Set-Content -LiteralPath "$Archive.sha256" -Value "$Hash *$([IO.Path]::GetFileName($Archive))" -Encoding ASCII
    Assert-ArchiveHash $Archive
    Write-Host "Backup completed: $Archive"
    return 0
  } catch {
    foreach ($File in @($Archive,"$Archive.sha256")) { if (Test-Path -LiteralPath $File) { Remove-Item -LiteralPath $File -Force } }
    throw
  } finally { if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force } }
}
Backup-LiveSetup @PSBoundParameters
