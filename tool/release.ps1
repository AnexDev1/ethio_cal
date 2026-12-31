# Makes the bundle to upload to Google Play:
#   powershell -ExecutionPolicy Bypass -File tool\release.ps1
# The first time, it asks for a password and creates your upload key.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$props = Join-Path $root 'android\key.properties'
$store = Join-Path $HOME 'zare-upload.jks'
$bundle = Join-Path $root 'build\app\outputs\bundle\release\app-release.aab'

function Find-Keytool {
    $found = Get-Command keytool -ErrorAction SilentlyContinue
    if ($found) { return $found.Source }
    $places = @("$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe")
    if ($env:JAVA_HOME) { $places += "$env:JAVA_HOME\bin\keytool.exe" }
    foreach ($p in $places) { if (Test-Path $p) { return $p } }
    throw 'keytool was not found. Install Android Studio or a JDK.'
}

function Read-Password([string]$prompt) {
    $secure = Read-Host $prompt -AsSecureString
    return (New-Object System.Net.NetworkCredential('', $secure)).Password
}

$keytool = Find-Keytool

if (-not (Test-Path $props)) {
    if (Test-Path $store) { throw "$store already exists, but android\key.properties does not. Write key.properties by hand (see docs\PUBLISHING.md) so that your key is not replaced." }
    Write-Host 'Choose a password for your upload key. Nothing shows while you type.'
    $password = Read-Password 'Password (8 or more letters, digits or . _ - ! @ % +)'
    if ($password -cnotmatch '^[A-Za-z0-9._!@%+-]{8,}$') { throw 'That password is too short or has other characters. Run this again.' }
    if ($password -cne (Read-Password 'The same password again')) { throw 'The passwords are different. Run this again.' }
    $env:ZARE_KEY_PASSWORD = $password
    try {
        & $keytool -genkeypair -keystore $store -storetype PKCS12 -keyalg RSA -keysize 2048 -validity 10000 -alias upload -dname 'CN=Software Guy' -storepass:env ZARE_KEY_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw 'The key could not be created.' }
    } finally { Remove-Item Env:\ZARE_KEY_PASSWORD }
    $lines = "storeFile=$($store -replace '\\', '/')", "storePassword=$password", 'keyAlias=upload', "keyPassword=$password"
    [IO.File]::WriteAllText($props, ($lines -join "`n") + "`n", (New-Object System.Text.UTF8Encoding $false))
    Write-Host "Created $store"
    Write-Host 'Back up this file and its password now. You need them for every update.' -ForegroundColor Yellow
}

if (Test-Path $bundle) { Remove-Item $bundle }
Push-Location $root
try { flutter build appbundle --release; if ($LASTEXITCODE -ne 0) { throw 'The build failed.' } } finally { Pop-Location }

$certificate = (& $keytool -printcert -jarfile $bundle) -join "`n"
if ($certificate -match 'CN=Android Debug' -or $certificate -notmatch 'SHA256') { throw 'The bundle is not signed with your upload key. Check android\key.properties.' }
Write-Host "Ready to upload, signed with your key: $bundle" -ForegroundColor Green
explorer.exe "/select,$bundle"
