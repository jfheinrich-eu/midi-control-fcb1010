# Mobius Backup Script

- Date: 2026-12-24
- Files changed:
  - `scripts/maintenance/Backup-Mobius.ps1`
  - `docs/BACKUP-MOBIUS.md`
- What changed:
  - Made the Mobius backup script work in Windows PowerShell 5.1 and PowerShell 7 on Windows and Linux.
  - Replaced Windows-only environment variables and path separators with platform-aware defaults.
  - Kept the Windows backup destination rooted at `%USERPROFILE%\Documents`, avoiding redirected known-folder locations such as OneDrive.
  - Added `-Source` and `-BackupRoot` parameters for explicit cross-platform paths.
  - Added Linux detection for XDG configuration, `~/.config`, and Wine prefixes.
  - Preserved the timestamped ZIP archive and sha256sum-compatible checksum format.
- Why:
  - The previous script used Windows-only `LOCALAPPDATA`, `USERPROFILE`, and backslash path fragments, so it could not resolve paths in a Linux PowerShell session.
- Validation performed:
  - Run the script with temporary explicit source and backup directories under Linux with PowerShell 7.
  - Verify that a ZIP archive and matching `.sha256` file are created.
  - Confirm by inspection that the default Windows backup path is `%USERPROFILE%\Documents\Backups\Mobius`.
