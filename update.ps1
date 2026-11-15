$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
& git pull --ff-only
if ($LASTEXITCODE -ne 0) { throw 'Update stopped: git pull failed. Existing data is unchanged.' }
& (Join-Path $PSScriptRoot 'install.ps1')
