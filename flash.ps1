param([Parameter(Mandatory=$true)][string]$Port, [string]$ExpectedMac)
$ErrorActionPreference = 'Stop'
if (!$ExpectedMac) {
    $localConfig = Join-Path $PSScriptRoot 'flash.local.json'
    if (Test-Path -LiteralPath $localConfig) {
        $ExpectedMac = (Get-Content -LiteralPath $localConfig -Raw | ConvertFrom-Json).expected_mac
    }
}
if ($ExpectedMac -notmatch '^([0-9a-fA-F]{2}:){5}[0-9a-fA-F]{2}$') {
    throw 'Supply -ExpectedMac with the target board MAC, or configure flash.local.json.'
}
$env:Path += ';' + [Environment]::GetEnvironmentVariable('Path','User')
$tool = (Get-Command esptool.exe -ErrorAction SilentlyContinue).Source
if (!$tool) { throw 'esptool 5 missing. Run setup.ps1 first.' }
$bins = Join-Path $PSScriptRoot 'binaries'
foreach ($file in 'Switch2Dual.ino.bootloader.bin','Switch2Dual.ino.partitions.bin','boot_app0.bin','Switch2Dual.ino.bin') {
    if (!(Test-Path -LiteralPath (Join-Path $bins $file) -PathType Leaf)) {
        throw "Missing $file. Run build.ps1 first."
    }
}
$identity = & $tool --chip esp32s3 --port $Port --after no-reset read-mac 2>&1
if ($LASTEXITCODE -ne 0) { throw ($identity -join "`n") }
if (($identity -join "`n") -notmatch [regex]::Escape($ExpectedMac)) { throw 'Board MAC mismatch; refusing to flash.' }
& $tool --chip esp32s3 --port $Port --baud 921600 --after watchdog-reset write-flash --flash-mode dio --flash-freq 80m --flash-size 16MB 0x0 (Join-Path $bins 'Switch2Dual.ino.bootloader.bin') 0x8000 (Join-Path $bins 'Switch2Dual.ino.partitions.bin') 0xe000 (Join-Path $bins 'boot_app0.bin') 0x10000 (Join-Path $bins 'Switch2Dual.ino.bin')
if ($LASTEXITCODE -ne 0) { throw 'Flash failed.' }
Write-Host 'Release BOOT, then press RESET/EN once if still in download mode.'
