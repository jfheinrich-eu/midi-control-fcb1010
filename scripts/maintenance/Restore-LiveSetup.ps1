<#
.SYNOPSIS
    Restores verified Live Setup configuration directories with rollback copies.
.PARAMETER Archive
    ZIP created by Backup-LiveSetup.ps1, with its adjacent SHA256 file.
.PARAMETER Configuration
    Local destination inventory. Paths are never taken from the archive.
.PARAMETER Component
    Optional list of component IDs to restore.
.EXAMPLE
    .\Restore-LiveSetup.ps1 -Archive D:\Backups\LiveSetup_example.zip -Configuration C:\Private\music.json -WhatIf
.OUTPUTS
    System.Int32. Returns 0 on success or preview; throws on failure.
#>
[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
param([Parameter(Mandatory)][string]$Archive,
	[Parameter(Mandatory)][string]$Configuration,
	[string[]]$Component)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/LiveSetup.Backup.Common.ps1"
function Restore-LiveSetup {
	[CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
	[OutputType([int])]
	param([string]$Archive, [string]$Configuration, [string[]]$Component)
	$Archive = [IO.Path]::GetFullPath($Archive)
	Assert-ArchiveHash $Archive
	$Inventory = @(Read-LiveSetupInventory $Configuration)
	if ($Component) {
		foreach ($Id in $Component) { if ($Id -notin $Inventory.Id) { throw "Unknown component: $Id" } }
		$Inventory = @($Inventory | Where-Object { $_.Id -in $Component })
	}
	$Stage = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid().ToString('N'))
	$Changes = @()
	try {
		# Extract only after checking every entry for traversal and ambiguous names.
		$Zip = [IO.Compression.ZipFile]::OpenRead($Archive)
		try {
			$Names = @{}
			foreach ($Entry in $Zip.Entries) {
				$Name = $Entry.FullName.Replace('\', '/')
				if ($Name -match '(^/|:|(^|/)\.\.?(/|$)|//)' -or $Names.ContainsKey($Name)) { throw "Unsafe ZIP entry: $Name" }
				$Names[$Name] = $true
			}
		}
		finally { $Zip.Dispose() }
		[IO.Compression.ZipFile]::ExtractToDirectory($Archive, $Stage)
		$Manifest = Get-Content -LiteralPath (Join-Path $Stage 'manifest.json') -Raw | ConvertFrom-Json
		if ($Manifest.schemaVersion -ne 1) { throw 'Unsupported manifest schema.' }
		foreach ($Item in $Inventory) {
			if ($Item.Id -notin $Manifest.components) { throw "Missing component: $($Item.Id)" }
			Assert-PlainDirectory (Join-Path (Join-Path $Stage 'components') $Item.Id)
			if (Test-PathOverlap $Item.Path $Archive) { throw 'Destination overlaps archive.' }
			$Parent = Split-Path -Parent $Item.Path
			$Dir = Get-Item -LiteralPath $Parent -Force
			for (; $null -ne $Dir; $Dir = $Dir.Parent) {
				if ($Dir -isnot [System.IO.DirectoryInfo]) {
					throw "Unsafe destination parent '$($Dir.FullName)': Not a directory."
				}

				if ($Dir.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
					throw "Unsafe destination parent '$($Dir.FullName)': Reparse point detected."
				}
			}
			if (Test-Path -LiteralPath $Item.Path) { Assert-PlainDirectory $Item.Path }
		}
		if (!$PSCmdlet.ShouldProcess(($Inventory.Path -join ', '), 'Replace configuration directories and retain rollback copies')) { return 0 }
		foreach ($Item in $Inventory) {
			$Suffix = [guid]::NewGuid().ToString('N')
			$New = "$($Item.Path).restore-$Suffix"
			$Old = "$($Item.Path).rollback-$Suffix"
			$Change = [pscustomobject]@{ Path = $Item.Path; New = $New; Old = $Old; Moved = $false; Installed = $false }
			$Changes += $Change
			Copy-PlainDirectory (Join-Path (Join-Path $Stage 'components') $Item.Id) $New
			if (Test-Path -LiteralPath $Item.Path) { [IO.Directory]::Move($Item.Path, $Old); $Change.Moved = $true }
			[IO.Directory]::Move($New, $Item.Path); $Change.Installed = $true
		}
		foreach ($Change in $Changes) { if ($Change.Moved) { Write-Host "Rollback copy: $($Change.Old)" } }
		return 0
	}
 catch {
		for ($i = $Changes.Count - 1; $i -ge 0; $i--) {
			$Change = $Changes[$i]
			try {
				if ($Change.Installed) { [IO.Directory]::Move($Change.Path, $Change.New) }
				if ($Change.Moved) { [IO.Directory]::Move($Change.Old, $Change.Path) }
				if (Test-Path -LiteralPath $Change.New) { Remove-Item -LiteralPath $Change.New -Recurse -Force -WhatIf:$false -Confirm:$false }
			}
			catch { Write-Warning "Manual rollback required: $($Change.Path), $($Change.Old), $($Change.New)" }
		}
		throw
	}
 finally { if (Test-Path -LiteralPath $Stage) { Remove-Item -LiteralPath $Stage -Recurse -Force -WhatIf:$false -Confirm:$false } }
}
Restore-LiveSetup @PSBoundParameters
