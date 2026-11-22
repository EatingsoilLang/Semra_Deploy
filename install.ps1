$ErrorActionPreference = 'Stop'
Set-Location -LiteralPath $PSScriptRoot
function Invoke-Docker {
    param([string[]]$DockerArgs)
    & docker @DockerArgs
    if ($LASTEXITCODE -ne 0) { throw "Docker command failed: $($DockerArgs -join ' ')" }
}
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { throw 'Install and start Docker Desktop with Linux containers first.' }
Invoke-Docker -DockerArgs @('info', '--format', '{{.OSType}}')
$dockerOS = (& docker info --format '{{.OSType}}').Trim()
if ($dockerOS -ne 'linux') { throw 'Switch Docker Desktop to Linux containers.' }
Invoke-Docker -DockerArgs @('compose', 'version')
$version = (Get-Content VERSION -Raw).Trim()
$machineArch = (& docker info --format '{{.Architecture}}').Trim()
switch ($machineArch) {
    'aarch64' { $arch = 'arm64' }
    'arm64' { $arch = 'arm64' }
    'x86_64' { $arch = 'amd64' }
    'amd64' { $arch = 'amd64' }
    default { throw "Unsupported architecture: $machineArch" }
}
if (-not (Test-Path .env)) {
    $projectName = if ($env:COMPOSE_PROJECT_NAME) { $env:COMPOSE_PROJECT_NAME } else { 'semra-demo' }
    & docker volume inspect "${projectName}_metadata" *> $null
    if ($LASTEXITCODE -eq 0) { throw 'Existing database volume found. Restore its .env first; no data was changed.' }
    Copy-Item .env.example .env
}
$lines = @(Get-Content .env)
foreach ($key in @('SEMRA_POSTGRES_PASSWORD', 'SEMRA_META_PASSWORD', 'SEMRA_INTERNAL_TOKEN')) {
    if (-not ($lines | Where-Object { $_ -match "^$key=.+" })) {
        $bytes = New-Object byte[] 32
        $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
        try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
        $value = [BitConverter]::ToString($bytes).Replace('-', '').ToLowerInvariant()
        $found = $false
        $lines = @($lines | ForEach-Object { if ($_ -match "^$key=") { $found = $true; "$key=$value" } else { $_ } })
        if (-not $found) { $lines += "$key=$value" }
    }
}
[IO.File]::WriteAllLines((Join-Path $PSScriptRoot '.env'), [string[]]$lines, [Text.Encoding]::ASCII)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$asset = "semra-$version-linux-$arch.tar.gz"
$base = "https://github.com/EatingsoilLang/Semra_Deploy/releases/download/$version"
function Get-ReleaseAsset {
    param([string]$Name, [string]$Destination)
    try { Invoke-WebRequest -UseBasicParsing -Uri "$base/$Name" -OutFile $Destination; return } catch { }
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        & gh auth status *> $null
        if ($LASTEXITCODE -eq 0) {
            & gh release download $version --repo EatingsoilLang/Semra_Deploy --pattern $Name --output $Destination --clobber
            if ($LASTEXITCODE -ne 0) { throw 'Release download failed. Check repository access.' }
            return
        }
    }
    $previousPrompt = $env:GIT_TERMINAL_PROMPT
    try {
        $env:GIT_TERMINAL_PROMPT = '0'
        $credentialLines = "protocol=https`nhost=github.com`npath=EatingsoilLang/Semra_Deploy.git`n`n" | & git credential fill 2>$null
        $credentials = @{}
        foreach ($line in $credentialLines) {
            $parts = $line -split '=', 2
            if ($parts.Length -eq 2) { $credentials[$parts[0]] = $parts[1] }
        }
        if ($credentials['password']) {
            $headers = @{ Authorization = 'Bearer ' + $credentials['password']; Accept = 'application/vnd.github+json' }
            $release = Invoke-RestMethod -Uri "https://api.github.com/repos/EatingsoilLang/Semra_Deploy/releases/tags/$version" -Headers $headers
            $item = $release.assets | Where-Object { $_.name -eq $Name } | Select-Object -First 1
            if (-not $item) { throw 'Release asset not found.' }
            $headers.Accept = 'application/octet-stream'
            Invoke-WebRequest -UseBasicParsing -Uri $item.url -Headers $headers -OutFile $Destination
            return
        }
    } finally { $env:GIT_TERMINAL_PROMPT = $previousPrompt }
    try { Invoke-WebRequest -UseBasicParsing -Uri "$base/$Name" -OutFile $Destination }
    catch { throw 'For a private repository, install GitHub CLI and run gh auth login with an authorized account.' }
}
New-Item -ItemType Directory -Path .release-cache -Force | Out-Null
Get-ReleaseAsset 'SHA256SUMS' '.release-cache/SHA256SUMS'
$entry = Get-Content .release-cache/SHA256SUMS | Where-Object { ($_ -split '\s+', 2)[1] -eq $asset }
if (-not $entry) { throw 'Release checksum is missing for this architecture.' }
$expected = ($entry -split '\s+')[0]
$localEntry = Get-Content SHA256SUMS | Where-Object { ($_ -split '\s+', 2)[1] -eq $asset }
if (-not $localEntry -or ($localEntry -split '\s+')[0] -ne $expected) { throw 'Release checksums differ from this deployment revision; update the repository first.' }
$archive = Join-Path '.release-cache' $asset
if (-not (Test-Path $archive) -or (Get-FileHash $archive -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) {
    Write-Host "Downloading protected runtime: $version ($arch)"
    Get-ReleaseAsset $asset "$archive.part"
    if ((Get-FileHash "$archive.part" -Algorithm SHA256).Hash.ToLowerInvariant() -ne $expected) { throw 'Checksum mismatch; archive was not loaded.' }
    Move-Item "$archive.part" $archive -Force
}
Invoke-Docker -DockerArgs @('load', '--input', $archive)
Invoke-Docker -DockerArgs @('compose', 'up', '-d', 'web')
$portLine = $lines | Where-Object { $_ -match '^SEMRA_WEB_PORT=' } | Select-Object -Last 1
$port = if ($env:SEMRA_WEB_PORT) { $env:SEMRA_WEB_PORT } elseif ($portLine) { ($portLine -split '=', 2)[1] } else { '5173' }
$ready = $false
for ($attempt = 0; $attempt -lt 90; $attempt++) {
    try { $null = Invoke-RestMethod -Uri "http://127.0.0.1:$port/api/v1/model/status" -TimeoutSec 5; $ready = $true; break } catch { Start-Sleep -Seconds 2 }
}
if (-not $ready) { & docker compose logs --tail 50 api web; throw 'Startup did not become ready. Inspect docker compose logs.' }
Write-Host "Ready: http://127.0.0.1:$port"
Write-Host 'Configure your model, datasource, and business domain in the web console.'
