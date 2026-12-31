# Shared helpers. No operations are executed when dot-sourced except assembly loading.
Add-Type -AssemblyName System.IO.Compression.FileSystem
function Test-PathOverlap([string]$A,[string]$B) {
  $Sep = [IO.Path]::DirectorySeparatorChar
  $A = $A.TrimEnd($Sep) + $Sep; $B = $B.TrimEnd($Sep) + $Sep
  return ($A.StartsWith($B,[StringComparison]::OrdinalIgnoreCase) -or $B.StartsWith($A,[StringComparison]::OrdinalIgnoreCase))
}
function Read-LiveSetupInventory([string]$Configuration) {
  $Data = Get-Content -LiteralPath $Configuration -Raw | ConvertFrom-Json
  $Items = @($Data.components)
  if (!$Items.Count) { throw 'Empty inventory.' }
  $Seen = @{}
  foreach ($Item in $Items) {
    if ($Item.id -notmatch '^[A-Za-z0-9][A-Za-z0-9_-]*$' -or $Seen.ContainsKey($Item.id)) { throw 'Invalid or duplicate component ID.' }
    if (![IO.Path]::IsPathRooted($Item.path) -or $Item.path -match '^[A-Za-z]:[^\\/]') { throw 'Absolute paths required.' }
    $Path = [IO.Path]::GetFullPath($Item.path)
    if ($Path.TrimEnd([IO.Path]::DirectorySeparatorChar) -eq [IO.Path]::GetPathRoot($Path).TrimEnd([IO.Path]::DirectorySeparatorChar)) { throw 'Root directories are forbidden.' }
    foreach ($Other in $Seen.Values) { if (Test-PathOverlap $Path $Other) { throw 'Overlapping inventory paths.' } }
    $Seen[$Item.id] = $Path
    [pscustomobject]@{ Id = [string]$Item.id; Path = $Path }
  }
}
function Assert-PlainDirectory([string]$Path) {
  $Dir = Get-Item -LiteralPath $Path -Force
  if (!$Dir.PSIsContainer) { throw "Not a directory: $Path" }
  for ($Parent = $Dir; $null -ne $Parent; $Parent = $Parent.Parent) {
    if ($Parent.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Link forbidden: $Parent" }
  }
  foreach ($Child in Get-ChildItem -LiteralPath $Path -Force) {
    if ($Child.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Link forbidden: $Child" }
    if ($Child.PSIsContainer) { Assert-PlainDirectory $Child.FullName }
  }
}
function Copy-PlainDirectory([string]$Source,[string]$Target) {
  $null = New-Item -ItemType Directory -Path $Target
  foreach ($Child in Get-ChildItem -LiteralPath $Source -Force) {
    if ($Child.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Link forbidden: $Child" }
    $Dest = Join-Path $Target $Child.Name
    if ($Child.PSIsContainer) { Copy-PlainDirectory $Child.FullName $Dest }
    else { [IO.File]::Copy($Child.FullName,$Dest) }
  }
}
function Assert-ArchiveHash([string]$Archive) {
  $Line = (Get-Content -LiteralPath "$Archive.sha256" -Raw).Trim()
  if ($Line -notmatch '^([a-fA-F0-9]{64}) \*(.+)$') { throw 'Invalid checksum format.' }
  if ($Matches[2] -cne [IO.Path]::GetFileName($Archive)) { throw 'Checksum filename mismatch.' }
  if ((Get-FileHash -LiteralPath $Archive -Algorithm SHA256).Hash -ne $Matches[1]) { throw 'SHA256 verification failed.' }
}
