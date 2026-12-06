param(
    [string]$Keystore = "$env:USERPROFILE\keys\letopis-upload.keystore",
    [string]$Alias = "letopis",
    [switch]$Debug,
    [switch]$Saved
)

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$godot = Join-Path (Split-Path -Parent $root) "Godot_v4.7.2-stable_win64_console.exe"
$out = Join-Path $root "build\android\letopis.aab"
New-Item -ItemType Directory -Force (Split-Path -Parent $out) | Out-Null

& $godot --headless --path $root -s tools/make_icon.gd

if ($Debug) {
    & $godot --headless --path $root --export-debug "Android" $out
} elseif ($Saved) {
    & $godot --headless --path $root --export-release "Android" $out
} else {
    if (-not (Test-Path $Keystore)) { throw "Keystore not found: $Keystore" }
    $secure = Read-Host "Keystore password" -AsSecureString
    $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR([Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure))
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $Keystore
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $Alias
    $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $plain
    try {
        & $godot --headless --path $root --export-release "Android" $out
    } finally {
        Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
    }
}

if (Test-Path $out) { Get-Item $out | Select-Object FullName, Length } else { throw "Export failed" }
