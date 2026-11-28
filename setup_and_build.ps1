# ============================================================
# Horn Guard - Full Setup & APK Build Script
# Run this in PowerShell as Administrator
# ============================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   HORN GUARD - Auto Setup & APK Builder   " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# ── Paths ────────────────────────────────────────────────────
$FlutterDir   = "C:\flutter"
$AndroidSdk   = "$env:LOCALAPPDATA\Android\Sdk"
$JavaDir      = "C:\Program Files\Microsoft\jdk-17"
$ProjectDir   = $PSScriptRoot   # horn_stopper folder

# ── Step 1: Install Java 17 (via winget) ─────────────────────
Write-Host "[1/6] Installing Java 17..." -ForegroundColor Yellow
$javaExe = "$JavaDir\bin\java.exe"
if (!(Test-Path $javaExe)) {
    winget install --id Microsoft.OpenJDK.17 --accept-source-agreements --accept-package-agreements --silent
    Write-Host "     Java 17 installed." -ForegroundColor Green
} else {
    Write-Host "     Java 17 already present. Skipping." -ForegroundColor Green
}

# Set JAVA_HOME
$env:JAVA_HOME = $JavaDir
[System.Environment]::SetEnvironmentVariable("JAVA_HOME", $JavaDir, "Machine")
$env:PATH = "$JavaDir\bin;$env:PATH"

# ── Step 2: Install Android Command-Line Tools ────────────────
Write-Host "[2/6] Setting up Android SDK..." -ForegroundColor Yellow
$cmdlineTools = "$AndroidSdk\cmdline-tools\latest\bin\sdkmanager.bat"
if (!(Test-Path $cmdlineTools)) {
    $clToolsUrl = "https://dl.google.com/android/repository/commandlinetools-win-11076708_latest.zip"
    $clToolsZip = "$env:TEMP\cmdline-tools.zip"
    $clToolsExtract = "$env:TEMP\cmdline-tools-extract"

    Write-Host "     Downloading Android Command-Line Tools..." -ForegroundColor Gray
    Invoke-WebRequest -Uri $clToolsUrl -OutFile $clToolsZip -UseBasicParsing

    Expand-Archive -Path $clToolsZip -DestinationPath $clToolsExtract -Force

    $destPath = "$AndroidSdk\cmdline-tools\latest"
    New-Item -ItemType Directory -Force -Path $destPath | Out-Null
    Copy-Item "$clToolsExtract\cmdline-tools\*" -Destination $destPath -Recurse -Force
    Remove-Item $clToolsZip, $clToolsExtract -Recurse -Force
    Write-Host "     Android command-line tools installed." -ForegroundColor Green
} else {
    Write-Host "     Android SDK already present. Skipping." -ForegroundColor Green
}

# Set ANDROID_HOME
$env:ANDROID_HOME = $AndroidSdk
[System.Environment]::SetEnvironmentVariable("ANDROID_HOME", $AndroidSdk, "Machine")
$env:PATH = "$AndroidSdk\cmdline-tools\latest\bin;$AndroidSdk\platform-tools;$env:PATH"

# Accept licenses and install required SDK packages
Write-Host "     Installing Android SDK packages (this takes a few minutes)..." -ForegroundColor Gray
$sdkManager = "$AndroidSdk\cmdline-tools\latest\bin\sdkmanager.bat"

# Accept all licenses automatically
Write-Output "y`ny`ny`ny`ny`ny`ny" | & $sdkManager --licenses 2>&1 | Out-Null

& $sdkManager `
    "platform-tools" `
    "platforms;android-34" `
    "build-tools;34.0.0" `
    "ndk;27.0.12077973" `
    2>&1 | Out-Null

Write-Host "     Android SDK packages installed." -ForegroundColor Green

# ── Step 3: Install Flutter ───────────────────────────────────
Write-Host "[3/6] Installing Flutter..." -ForegroundColor Yellow
if (!(Test-Path "$FlutterDir\bin\flutter.bat")) {
    $flutterUrl = "https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.27.1-stable.zip"
    $flutterZip = "$env:TEMP\flutter.zip"

    Write-Host "     Downloading Flutter SDK (~700MB, please wait)..." -ForegroundColor Gray
    Invoke-WebRequest -Uri $flutterUrl -OutFile $flutterZip -UseBasicParsing

    Write-Host "     Extracting Flutter..." -ForegroundColor Gray
    Expand-Archive -Path $flutterZip -DestinationPath "C:\" -Force
    Remove-Item $flutterZip -Force
    Write-Host "     Flutter installed at C:\flutter" -ForegroundColor Green
} else {
    Write-Host "     Flutter already installed. Skipping." -ForegroundColor Green
}

$env:PATH = "$FlutterDir\bin;$env:PATH"
[System.Environment]::SetEnvironmentVariable("PATH", "$FlutterDir\bin;$AndroidSdk\cmdline-tools\latest\bin;$AndroidSdk\platform-tools;" + [System.Environment]::GetEnvironmentVariable("PATH","Machine"), "Machine")

# ── Step 4: Download YAMNet Model ─────────────────────────────
Write-Host "[4/6] Downloading YAMNet audio model..." -ForegroundColor Yellow
$modelPath = "$ProjectDir\assets\models\yamnet.tflite"
if (!(Test-Path $modelPath)) {
    $yamnetUrl = "https://storage.googleapis.com/tfhub-lite-models/google/lite-model/yamnet/classification/tflite/1.tflite"
    Write-Host "     Downloading yamnet.tflite (~3MB)..." -ForegroundColor Gray
    try {
        Invoke-WebRequest -Uri $yamnetUrl -OutFile $modelPath -UseBasicParsing
        Write-Host "     YAMNet model downloaded." -ForegroundColor Green
    } catch {
        Write-Host "     Could not auto-download. Trying alternate URL..." -ForegroundColor DarkYellow
        try {
            $altUrl = "https://tfhub.dev/google/lite-model/yamnet/classification/tflite/1?lite-format=tflite"
            Invoke-WebRequest -Uri $altUrl -OutFile $modelPath -UseBasicParsing
            Write-Host "     YAMNet model downloaded via alternate URL." -ForegroundColor Green
        } catch {
            Write-Host ""
            Write-Host "  ⚠ Could not auto-download YAMNet. Please download manually:" -ForegroundColor Red
            Write-Host "    URL: https://tfhub.dev/google/lite-model/yamnet/classification/tflite/1" -ForegroundColor White
            Write-Host "    Save to: $modelPath" -ForegroundColor White
            Write-Host ""
            Write-Host "  Press any key after placing the file to continue..." -ForegroundColor Yellow
            $null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        }
    }
} else {
    Write-Host "     YAMNet model already present. Skipping." -ForegroundColor Green
}

# ── Step 5: Update local.properties ───────────────────────────
Write-Host "[5/6] Configuring Android local.properties..." -ForegroundColor Yellow
$localProps = "$ProjectDir\android\local.properties"
$sdkPathEscaped = $AndroidSdk.Replace("\", "\\")
$flutterPathEscaped = $FlutterDir.Replace("\", "\\")
@"
sdk.dir=$sdkPathEscaped
flutter.sdk=$flutterPathEscaped
flutter.buildMode=release
flutter.versionName=1.0.0
flutter.versionCode=1
"@ | Set-Content -Path $localProps -Encoding UTF8
Write-Host "     local.properties updated." -ForegroundColor Green

# ── Step 6: Build APK ─────────────────────────────────────────
Write-Host "[6/6] Building APK..." -ForegroundColor Yellow
Write-Host "     Running flutter pub get..." -ForegroundColor Gray

Set-Location $ProjectDir
& "$FlutterDir\bin\flutter.bat" pub get
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: flutter pub get failed. Check output above." -ForegroundColor Red
    exit 1
}

Write-Host "     Building release APK (this takes 3-5 minutes)..." -ForegroundColor Gray
& "$FlutterDir\bin\flutter.bat" build apk --release --split-per-abi
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: APK build failed. Check output above." -ForegroundColor Red
    exit 1
}

# ── Done ──────────────────────────────────────────────────────
Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "   BUILD SUCCESSFUL!                        " -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host " APK files are at:" -ForegroundColor Cyan
$apkDir = "$ProjectDir\build\app\outputs\flutter-apk"
Get-ChildItem "$apkDir\*.apk" | ForEach-Object {
    Write-Host "   $($_.FullName)" -ForegroundColor White
}
Write-Host ""
Write-Host " HOW TO INSTALL ON PHONE:" -ForegroundColor Cyan
Write-Host "   1. Copy the APK file to your phone" -ForegroundColor White
Write-Host "      (use USB cable, WhatsApp to yourself, Google Drive, etc.)" -ForegroundColor Gray
Write-Host "   2. On your phone: Settings → Security → Enable 'Unknown Sources'" -ForegroundColor White
Write-Host "   3. Open the APK file on your phone → Install" -ForegroundColor White
Write-Host ""
Write-Host " Recommended APK to share: app-arm64-v8a-release.apk (modern phones)" -ForegroundColor Yellow
Write-Host ""

# Open the APK folder in Explorer
Start-Process explorer.exe $apkDir
