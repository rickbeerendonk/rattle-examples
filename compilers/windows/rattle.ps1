# Copyright © 2026 Rick Beerendonk

# Rattle only makes x86-64 Linux programs, so this runs the Linux compiler in a container.
# Usage: compilers\windows\rattle.ps1 run|prove PATH [ARGUMENT]...
# PATH is an example's folder, or any file inside it. The arguments go to the program.

param(
  [Parameter(Mandatory)][ValidateSet('run', 'prove')][string]$Command,
  [Parameter(Mandatory)][string]$Path,
  [Parameter(ValueFromRemainingArguments)][string[]]$Arguments = @()
)

$ErrorActionPreference = 'Stop'
$image = 'debian:trixie-slim@sha256:353279db7fe205451ab3aaf24621c31ce51c344b72fc8a1e9e8003dc03833747'
$examples = (Resolve-Path "$PSScriptRoot/../..").Path
$item = Get-Item -LiteralPath $Path
$folder = if ($item.PSIsContainer) { $item.FullName } else { $item.DirectoryName }

# The example is the nearest folder that has src/main.rt or src/main.rs.
while (-not ((Test-Path -LiteralPath "$folder/src/main.rt") -or (Test-Path -LiteralPath "$folder/src/main.rs"))) {
  if (-not $folder.StartsWith($examples, [StringComparison]::OrdinalIgnoreCase) -or $folder.Length -le $examples.Length) {
    throw "$Path is not in an example (open its src/main.rt)"
  }
  $folder = Split-Path -Parent $folder
}
if (-not $folder.StartsWith($examples, [StringComparison]::OrdinalIgnoreCase)) { throw "$folder is outside $examples" }
if (-not (Test-Path -LiteralPath "$examples/compilers/linux-x64/bin/rattle")) {
  throw "the compiler is not installed; see '00 - Install/readme.md'"
}

$inside = '/examples' + $folder.Substring($examples.Length).Replace('\', '/')
# The container has no network, and it can write only in the example's own folder.
docker run --rm -i --platform linux/amd64 --network none --cap-drop ALL --security-opt no-new-privileges `
  --volume "${examples}:/examples:ro" --volume "${folder}:$inside" $image `
  bash /examples/compilers/linux-x64/rattle-project.sh $Command $inside @Arguments
exit $LASTEXITCODE
