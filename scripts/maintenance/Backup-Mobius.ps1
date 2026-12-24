<#
.SYNOPSIS
    Creates and verifies a backup of the Mobius configuration.

.PARAMETER Source
    Mobius configuration directory. If omitted, the script detects the
    platform-specific default or a Wine Mobius installation.

.PARAMETER BackupRoot
    Directory for the ZIP archive and checksum file. If omitted, the
    platform-specific Documents directory is used.

.EXAMPLE
    pwsh -File ./scripts/maintenance/Backup-Mobius.ps1

.EXAMPLE
    pwsh -File ./scripts/maintenance/Backup-Mobius.ps1 -Source '/path/to/Mobius' -BackupRoot '/path/to/backups'

.NOTES
    Author: Jörg Heinrich
    Version: 2.0.0
    Created: 2026-12-13
    Updated: 2026-12-24

    Compatible with Windows PowerShell 5.1 and PowerShell 7 on Windows and Linux.
#>

[CmdletBinding()]
param(
  [string] $Source,
  [string] $BackupRoot
)

function Get-MobiusDefaultSource {
  [OutputType([string])]
  param()

  $IsWindowsPlatform = $false

  if ($null -ne (Get-Variable -Name IsWindows -Scope Global -ErrorAction SilentlyContinue)) {
    $IsWindowsPlatform = $IsWindows
  }
  elseif ($env:OS -eq 'Windows_NT') {
    $IsWindowsPlatform = $true
  }

  if ($IsWindowsPlatform) {
    $LocalApplicationData = $env:LOCALAPPDATA

    if ([string]::IsNullOrWhiteSpace($LocalApplicationData)) {
      $LocalApplicationData = Join-Path $env:USERPROFILE 'AppData\Local'
    }

    return Join-Path $LocalApplicationData (Join-Path 'Circular Labs' 'Mobius')
  }

  $CandidateDirectories = @()

  $XdgConfigHome = $env:XDG_CONFIG_HOME
  if (-not [string]::IsNullOrWhiteSpace($XdgConfigHome)) {
    $CandidateDirectories += Join-Path $XdgConfigHome (Join-Path 'Circular Labs' 'Mobius')
  }

  if (-not [string]::IsNullOrWhiteSpace($env:HOME)) {
    $LinuxConfigDirectory = Join-Path $env:HOME '.config'
    $LinuxConfigDirectory = Join-Path $LinuxConfigDirectory 'Circular Labs'
    $CandidateDirectories += Join-Path $LinuxConfigDirectory 'Mobius'

    $WinePrefix = $env:WINEPREFIX
    if ([string]::IsNullOrWhiteSpace($WinePrefix)) {
      $WinePrefix = Join-Path $env:HOME '.wine'
    }

    $UsersDirectory = Join-Path $WinePrefix (Join-Path 'drive_c' 'users')
    if (Test-Path -LiteralPath $UsersDirectory -PathType Container) {
      Get-ChildItem `
        -LiteralPath $UsersDirectory `
        -Directory `
        -ErrorAction SilentlyContinue |
        ForEach-Object {
          $WineMobiusDirectory = Join-Path $_.FullName 'AppData'
          $WineMobiusDirectory = Join-Path $WineMobiusDirectory 'Local'
          $WineMobiusDirectory = Join-Path $WineMobiusDirectory 'Circular Labs'
          $CandidateDirectories += Join-Path $WineMobiusDirectory 'Mobius'
        }
    }
  }

  foreach ($CandidateDirectory in $CandidateDirectories) {
    if (Test-Path -LiteralPath $CandidateDirectory -PathType Container) {
      return $CandidateDirectory
    }
  }

  throw [System.IO.DirectoryNotFoundException]::new(
    'Mobius configuration directory was not found. Use -Source to specify it explicitly.' +
    ' Checked Linux XDG, ~/.config, and Wine prefix locations.'
  )
}

function Get-MobiusDefaultBackupRoot {
  [OutputType([string])]
  param()

  $IsWindowsPlatform = $false

  if ($null -ne (Get-Variable -Name IsWindows -Scope Global -ErrorAction SilentlyContinue)) {
    $IsWindowsPlatform = $IsWindows
  }
  elseif ($env:OS -eq 'Windows_NT') {
    $IsWindowsPlatform = $true
  }

  if ($IsWindowsPlatform) {
    if ([string]::IsNullOrWhiteSpace($env:USERPROFILE)) {
      throw [System.InvalidOperationException]::new(
        'USERPROFILE is not set. Use -BackupRoot to specify the backup directory.'
      )
    }

    $DocumentsDirectory = Join-Path $env:USERPROFILE 'Documents'
    return Join-Path $DocumentsDirectory (Join-Path 'Backups' 'Mobius')
  }

  $DocumentsDirectory = $null

  if (-not [string]::IsNullOrWhiteSpace($env:XDG_DOCUMENTS_DIR)) {
    $DocumentsDirectory = $env:XDG_DOCUMENTS_DIR
  }
  elseif (-not [string]::IsNullOrWhiteSpace($env:HOME)) {
    $DocumentsDirectory = Join-Path $env:HOME 'Documents'
  }

  if ([string]::IsNullOrWhiteSpace($DocumentsDirectory)) {
    throw [System.InvalidOperationException]::new(
      'Could not determine a backup directory. Use -BackupRoot to specify it explicitly.'
    )
  }

  return Join-Path $DocumentsDirectory (Join-Path 'Backups' 'Mobius')
}

function Backup-Mobius {
    <#
    .SYNOPSIS
        Creates and verifies a backup of the Mobius configuration.

    .DESCRIPTION
        Creates a timestamped ZIP archive of the Mobius configuration
        directory in the user's backup directory.

        Calculates the SHA256 checksum and stores it in a separate
        checksum file compatible with sha256sum.

        Verifies the archive against the stored checksum.

        Throws a terminating exception if any relevant operation
        or integrity verification fails.

    .OUTPUTS
        System.Int32

        Returns 0 on successful backup and integrity verification.
        Throws a terminating exception on failure.

    .EXAMPLE
        Backup-Mobius -Source $Source -BackupRoot $BackupRoot

    .EXAMPLE
        Backup-Mobius -Verbose

    .EXAMPLE
        $ExitCode = Backup-Mobius

    .NOTES
        Compatible with Windows PowerShell 5.1 and PowerShell 7 on Windows and Linux.
    #>

  [CmdletBinding()]
  [OutputType([int])]
  param(
    [string] $Source,
    [string] $BackupRoot
  )

  $ErrorActionPreference = 'Stop'

  if ([string]::IsNullOrWhiteSpace($Source)) {
    $Source = Get-MobiusDefaultSource
  }

  if ([string]::IsNullOrWhiteSpace($BackupRoot)) {
    $BackupRoot = Get-MobiusDefaultBackupRoot
  }

  $Timestamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'

  $ArchiveName = "Mobius_$Timestamp.zip"
  $Destination = Join-Path $BackupRoot $ArchiveName
  $ChecksumFile = "$Destination.sha256"

  try {
    # Validate source directory
    Write-Verbose "Checking source directory: $Source"

    if (-not (Test-Path -LiteralPath $Source -PathType Container)) {
      throw [System.IO.DirectoryNotFoundException]::new(
        "Mobius configuration directory not found: $Source"
      )
    }

    # Prepare backup directory
    Write-Verbose "Preparing backup directory: $BackupRoot"

    New-Item `
      -ItemType Directory `
      -Force `
      -Path $BackupRoot |
      Out-Null

    # Create backup archive
    Write-Verbose "Creating backup archive: $Destination"

    Compress-Archive `
      -LiteralPath $Source `
      -DestinationPath $Destination

    # Calculate SHA256 checksum
    Write-Verbose 'Calculating SHA256 checksum'

    $FileHash = Get-FileHash `
      -LiteralPath $Destination `
      -Algorithm SHA256

    # Store checksum in sha256sum-compatible format
    Write-Verbose "Writing checksum file: $ChecksumFile"

    $ChecksumContent = '{0} *{1}' -f `
      $FileHash.Hash.ToLowerInvariant(), `
      $ArchiveName

    Set-Content `
      -LiteralPath $ChecksumFile `
      -Value $ChecksumContent `
      -Encoding ASCII

    # Read stored checksum
    Write-Verbose 'Reading stored SHA256 checksum'

    $StoredChecksum = (
      Get-Content -LiteralPath $ChecksumFile -Raw
    ).Trim()

    if ($StoredChecksum -notmatch '^([a-fA-F0-9]{64}) \*(.+)$') {
      throw [System.IO.InvalidDataException]::new(
        "Invalid checksum file format: $ChecksumFile"
      )
    }

    $ExpectedHash = $Matches[1]
    $ExpectedFileName = $Matches[2]

    if ($ExpectedFileName -cne $ArchiveName) {
      throw [System.IO.InvalidDataException]::new(
        'Checksum filename does not match backup archive.'
      )
    }

    # Recalculate checksum independently
    Write-Verbose 'Verifying backup integrity'

    $ActualHash = (
      Get-FileHash `
        -LiteralPath $Destination `
        -Algorithm SHA256
    ).Hash

    # Verify archive integrity
    if ($ActualHash.ToLowerInvariant() -cne $ExpectedHash.ToLowerInvariant()) {
      throw [System.IO.InvalidDataException]::new(
        "SHA256 verification failed. Expected: $ExpectedHash; " +
        "Actual: $ActualHash"
      )
    }

    Write-Host "Backup completed: $Destination" `
      -ForegroundColor Green

    Write-Host "Checksum file:    $ChecksumFile"
    Write-Host "SHA256:           $ActualHash"

    Write-Host 'Integrity check:  PASS' `
      -ForegroundColor Green

    return 0
  }
  catch {
    throw [System.InvalidOperationException]::new(
      "Mobius backup failed: $($_.Exception.Message)",
      $_.Exception
    )
  }
}

Backup-Mobius -Source $Source -BackupRoot $BackupRoot
