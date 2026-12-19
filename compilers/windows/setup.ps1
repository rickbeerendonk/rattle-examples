# Copyright © 2026 Rick Beerendonk

# Downloads Rattle's compiler and installs it in compilers\linux-x64. Run it once.
# The archive is an unofficial build, so its hash is checked and it only runs in a container without network access.

$ErrorActionPreference = 'Stop'
$url = 'https://github.com/Decryptu/rattle-prebuilt/releases/download/build-3237c1496/rattle-bootstrapped.tar.zst'
$sha256 = '90d6f508b55c08c34d7ed2f948891975eb593b5cfc6d047a7a9200d4191fb03c'
$compilers = (Resolve-Path "$PSScriptRoot/..").Path
$archive = "$compilers/.download/rattle-bootstrapped.tar.zst"

docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "no container engine is running; see '00 - Install/readme.md'" }

New-Item -ItemType Directory -Force "$compilers/.download" | Out-Null
if (-not (Test-Path $archive) -or (Get-FileHash $archive -Algorithm SHA256).Hash -ne $sha256) {
  Write-Host 'Downloading the compiler (286 MB)'
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -Uri $url -OutFile $archive
}
if ((Get-FileHash $archive -Algorithm SHA256).Hash -ne $sha256) { Remove-Item $archive; throw 'the download has the wrong hash' }

docker build --quiet --platform linux/amd64 --tag rattle-examples-setup "$compilers/build" | Out-Null
if ($LASTEXITCODE -ne 0) { throw 'the setup image could not be built' }
docker run --rm --platform linux/amd64 --network none --cap-drop ALL --security-opt no-new-privileges `
  --volume "${compilers}/build:/build:ro" --volume "${compilers}/.download:/download:ro" --volume "${compilers}/linux-x64:/output" `
  rattle-examples-setup bash /build/install.sh /download/rattle-bootstrapped.tar.zst /output
exit $LASTEXITCODE
