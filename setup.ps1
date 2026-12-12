param([string]$PythonIndex)
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$bin = Join-Path $HOME '.local\bin'
$env:Path += ";$bin;" + [Environment]::GetEnvironmentVariable('Path','User')

function Assert-CommandSuccess([string]$Task) {
    if ($LASTEXITCODE -ne 0) { throw "$Task failed (exit $LASTEXITCODE)." }
}

if (!(Get-Command uv.exe -ErrorAction SilentlyContinue)) {
    & winget.exe install --id astral-sh.uv -e --source winget --scope user --accept-source-agreements --accept-package-agreements
    Assert-CommandSuccess 'uv installation'
    $env:Path += ';' + [Environment]::GetEnvironmentVariable('Path','User')
}

if (!(Get-Command arduino-cli.exe -ErrorAction SilentlyContinue)) {
    if (![Environment]::Is64BitOperatingSystem) { throw 'Arduino CLI setup requires 64-bit Windows.' }
    $zip = Join-Path ([IO.Path]::GetTempPath()) ("arduino-" + [guid]::NewGuid() + ".zip")
    try {
        Invoke-WebRequest -UseBasicParsing -Uri 'https://downloads.arduino.cc/arduino-cli/arduino-cli_1.6.0_Windows_64bit.zip' -OutFile $zip
        if ((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne '2769b9b282ce597db9679d8ec14d726d57004ca4205ef4d7a795bf36b6cdc9d8') {
            throw 'Arduino CLI archive checksum mismatch.'
        }
        New-Item -ItemType Directory -Force -Path $bin | Out-Null
        & tar.exe -xf $zip -C $bin arduino-cli.exe
        Assert-CommandSuccess 'Arduino CLI extraction'
    } finally {
        if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
    }
}
$userPath = [Environment]::GetEnvironmentVariable('Path','User')
if ((Test-Path "$bin\arduino-cli.exe") -and ($userPath -split ';' -notcontains $bin)) {
    [Environment]::SetEnvironmentVariable('Path', "$bin;$userPath", 'User')
}
& arduino-cli.exe version
Assert-CommandSuccess 'Arduino CLI'

$toolBin = & uv.exe tool dir --bin
Assert-CommandSuccess 'uv tool directory'
$esptool = Join-Path $toolBin 'esptool.exe'
if (!(Test-Path -LiteralPath $esptool) -or !((& $esptool version) -match '^5\.')) {
    $options = @()
    if ($PythonIndex) { $options = @('--default-index', $PythonIndex) }
    & uv.exe tool install 'esptool>=5,<6' --python 3.13 @options
    Assert-CommandSuccess 'esptool installation'
}
& uv.exe tool update-shell
Assert-CommandSuccess 'uv PATH update'
& $esptool version
Assert-CommandSuccess 'esptool'

$index = 'https://espressif.github.io/arduino-esp32/package_esp32_index.json'
$urls = & arduino-cli.exe config get board_manager.additional_urls --json | ConvertFrom-Json
Assert-CommandSuccess 'Arduino configuration'
if ($urls -notcontains $index) {
    & arduino-cli.exe config add board_manager.additional_urls $index
    Assert-CommandSuccess 'ESP32 package index registration'
}
$cores = & arduino-cli.exe core list --json | ConvertFrom-Json
Assert-CommandSuccess 'Reading installed Arduino platforms'
$esp = $cores.platforms | Where-Object { $_.id -eq 'esp32:esp32' }
if ($esp.installed_version -ne '3.3.7') {
    if ($esp.installed_version) {
        throw "Shared ESP32 core $($esp.installed_version) already installed. Review other projects before switching to 3.3.7."
    }
    & arduino-cli.exe core update-index
    Assert-CommandSuccess 'Arduino index update'
    & arduino-cli.exe core install esp32:esp32@3.3.7
    Assert-CommandSuccess 'ESP32 core installation'
}
& arduino-cli.exe core list
Assert-CommandSuccess 'Arduino platforms'
Write-Host 'Setup complete. Open a new terminal to use the shared tools.'
