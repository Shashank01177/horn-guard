# ============================================================
# Horn Guard - Push to GitHub
# Usage: .\push_to_github.ps1 -Token "ghp_yourtoken"
# Or just run it and it will prompt you
# ============================================================

param(
    [string]$Token = "",
    [string]$RepoName = "horn-guard",
    [string]$Description = "Flutter app that listens for horn sounds and auto-pauses earphone audio",
    [string]$Visibility = "public"
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "   HORN GUARD - Push to GitHub            " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

# ── Get Token ─────────────────────────────────────────────────
if (-not $Token) {
    Write-Host " You need a GitHub Personal Access Token." -ForegroundColor Yellow
    Write-Host ""
    Write-Host " How to get one (30 seconds):" -ForegroundColor White
    Write-Host "   1. Open: https://github.com/settings/tokens/new" -ForegroundColor Cyan
    Write-Host "   2. Note: 'Horn Guard deploy'" -ForegroundColor White
    Write-Host "   3. Expiration: 7 days" -ForegroundColor White
    Write-Host "   4. Scopes: check 'repo' (full control)" -ForegroundColor White
    Write-Host "   5. Click 'Generate token'" -ForegroundColor White
    Write-Host "   6. Copy the token (starts with ghp_...)" -ForegroundColor White
    Write-Host ""
    $Token = Read-Host "Paste your token here"
}

$Username = "Shashank01177"
$headers = @{
    "Authorization" = "token $Token"
    "Accept"        = "application/vnd.github.v3+json"
    "User-Agent"    = "HornGuard-Deploy"
}

# ── Create GitHub Repo ────────────────────────────────────────
Write-Host "[1/4] Creating GitHub repository '$RepoName'..." -ForegroundColor Yellow

$body = @{
    name        = $RepoName
    description = $Description
    private     = ($Visibility -eq "private")
    auto_init   = $false
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod `
        -Uri "https://api.github.com/user/repos" `
        -Method POST `
        -Headers $headers `
        -Body $body `
        -ContentType "application/json"
    $repoUrl = $response.html_url
    $cloneUrl = $response.clone_url
    Write-Host "     Repo created: $repoUrl" -ForegroundColor Green
} catch {
    $errMsg = $_.ErrorDetails.Message | ConvertFrom-Json -ErrorAction SilentlyContinue
    if ($errMsg.errors[0].message -like "*already exists*") {
        Write-Host "     Repo already exists, pushing to existing repo." -ForegroundColor DarkYellow
        $cloneUrl = "https://github.com/$Username/$RepoName.git"
        $repoUrl  = "https://github.com/$Username/$RepoName"
    } else {
        Write-Host "ERROR creating repo: $_" -ForegroundColor Red
        exit 1
    }
}

# ── Init git in project ───────────────────────────────────────
Write-Host "[2/4] Initializing local git repository..." -ForegroundColor Yellow

$projectDir = $PSScriptRoot
Set-Location $projectDir

# Init if not already
if (!(Test-Path ".git")) {
    git init
    git checkout -b main 2>$null
}

git config user.name  $Username
git config user.email "cb.sc.u4aie24026@cb.students.amrita.edu"

# ── Stage & Commit ────────────────────────────────────────────
Write-Host "[3/4] Committing all files..." -ForegroundColor Yellow

git add .
git status --short

$commitMsg = "Initial commit: Horn Guard Flutter app

- Real-time horn detection using YAMNet TFLite
- Auto-pause Bluetooth/wired earphone audio
- Direct phone volume control  
- Background foreground service
- Cross-platform: Android + iOS
- Configurable sensitivity and audio source IDs"

git commit -m $commitMsg
Write-Host "     Committed!" -ForegroundColor Green

# ── Push ──────────────────────────────────────────────────────
Write-Host "[4/4] Pushing to GitHub..." -ForegroundColor Yellow

# Set remote with token embedded in URL
$authUrl = "https://${Token}@github.com/$Username/$RepoName.git"

# Remove existing remote if any
git remote remove origin 2>$null

git remote add origin $authUrl
git push -u origin main --force

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host "   SUCCESS! Code is on GitHub!            " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host ""
Write-Host " Your repository: $repoUrl" -ForegroundColor Cyan
Write-Host ""
Write-Host " Opening in browser..." -ForegroundColor Gray
Start-Process $repoUrl
