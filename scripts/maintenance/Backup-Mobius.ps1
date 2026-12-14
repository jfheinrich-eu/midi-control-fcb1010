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
        Backup-Mobius

    .EXAMPLE
        Backup-Mobius -Verbose

    .EXAMPLE
        $ExitCode = Backup-Mobius

    .NOTES
        Author: Jörg Heinrich
        Version: 1.1.0
        Created: 2026-12-13
        Updated: 2026-12-13

        Compatible with Windows PowerShell 5.1 and PowerShell 7.
    #>

  [CmdletBinding()]
  [OutputType([int])]
  param()

  $ErrorActionPreference = 'Stop'

  $Source = Join-Path $env:LOCALAPPDATA 'Circular Labs\Mobius'
  $BackupRoot = Join-Path $env:USERPROFILE 'Documents\Backups\Mobius'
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
    if ($ActualHash -ne $ExpectedHash) {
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

Backup-Mobius
