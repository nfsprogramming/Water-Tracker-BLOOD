$ErrorActionPreference = 'Stop'

$root = $PSScriptRoot
$repoRoot = Split-Path $root -Parent
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { "$env:LOCALAPPDATA\Android\Sdk" }
$buildTools = Join-Path $sdk 'build-tools\35.0.0'
$androidJar = Join-Path $sdk 'platforms\android-35\android.jar'
$aapt2 = Join-Path $buildTools 'aapt2.exe'
$zipalign = Join-Path $buildTools 'zipalign.exe'
$apksigner = Join-Path $buildTools 'apksigner.bat'

Push-Location $root
try {
    blood build water_android.main --release --emit cdylib --target android-arm64 -o libwater.so
    if ($LASTEXITCODE -ne 0) { throw 'blood build failed' }

    $outDir = Join-Path $root 'build'
    New-Item -ItemType Directory -Force $outDir | Out-Null
    $unaligned = Join-Path $outDir 'water-unaligned.apk'
    $aligned = Join-Path $outDir 'water-aligned.apk'
    $apk = Join-Path $repoRoot 'water-release.apk'

    & $aapt2 link --manifest (Join-Path $root 'AndroidManifest.xml') -I $androidJar -o $unaligned
    if ($LASTEXITCODE -ne 0) { throw 'aapt2 link failed' }

    python -c "import zipfile, sys; z = zipfile.ZipFile(sys.argv[1], 'a'); z.write(sys.argv[2], 'lib/arm64-v8a/libwater.so', compress_type=zipfile.ZIP_STORED); z.close()" $unaligned (Join-Path $root 'libwater.so')
    if ($LASTEXITCODE -ne 0) { throw 'failed to pack libwater.so uncompressed' }

    & $zipalign -P 16 -f 4 $unaligned $aligned
    if ($LASTEXITCODE -ne 0) { throw 'zipalign failed' }

    $keystore = Join-Path $root 'water-release.keystore'
    $ksPass = $env:WATER_KEYSTORE_PASS
    if (-not $ksPass) {
        throw 'Set WATER_KEYSTORE_PASS to sign the release APK (water-release.keystore is not committed).'
    }
    $ksAlias = if ($env:WATER_KEYSTORE_ALIAS) { $env:WATER_KEYSTORE_ALIAS } else { 'water' }
    if (-not (Test-Path $keystore)) {
        keytool -genkeypair -v -keystore $keystore -alias $ksAlias -keyalg RSA -keysize 2048 -validity 10000 `
            -storepass $ksPass -keypass $ksPass -dname 'CN=Water Tracker, O=Local, C=US'
        if ($LASTEXITCODE -ne 0) { throw 'keytool failed' }
    }

    & $apksigner sign --ks $keystore --ks-key-alias $ksAlias --ks-pass "pass:$ksPass" --key-pass "pass:$ksPass" --out $apk $aligned
    if ($LASTEXITCODE -ne 0) { throw 'apksigner sign failed' }

    Write-Host "Built signed release APK: $apk"
} finally {
    Pop-Location
}
