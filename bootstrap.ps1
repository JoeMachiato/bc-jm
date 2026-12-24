param(
    [switch]$SkipTests,
    [switch]$KeepStages
)

$root        = $PSScriptRoot
$bootstrapC  = Join-Path $root "bootstrap-c\main.c"
$compilerSrc = Join-Path $root "src\compiler.b"
$buildDir    = Join-Path $root "build"
$runTests    = Join-Path $root "tests\run-tests.ps1"

function Fail($msg) {
    Write-Host "FAIL  $msg" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $bootstrapC))  { Fail "Not found: $bootstrapC" }
if (-not (Test-Path $compilerSrc)) { Fail "Not found: $compilerSrc" }

New-Item -ItemType Directory -Force -Path $buildDir | Out-Null

Push-Location $buildDir
try {
    Remove-Item out.s, stage0.exe, stage1.exe, stage2.exe, stage3.exe, stage1.s, stage2.s, stage3.s -ErrorAction SilentlyContinue

    Write-Host "[Stage 0] Building C bootstrap compiler..." -ForegroundColor Cyan
    & gcc $bootstrapC -o stage0.exe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path stage0.exe)) { Fail "Stage 0 (gcc main.c) failed" }

    Write-Host "[Stage 1] stage0.exe -> stage1.exe" -ForegroundColor Cyan
    & .\stage0.exe $compilerSrc stage1.exe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path stage1.exe) -or -not (Test-Path out.s)) { Fail "Stage 1 failed" }
    Move-Item out.s stage1.s -Force

    Write-Host "[Stage 2] stage1.exe -> stage2.exe" -ForegroundColor Cyan
    & .\stage1.exe $compilerSrc stage2.exe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path stage2.exe) -or -not (Test-Path out.s)) { Fail "Stage 2 failed" }
    Move-Item out.s stage2.s -Force

    Write-Host "[Stage 3] stage2.exe -> stage3.exe" -ForegroundColor Cyan
    & .\stage2.exe $compilerSrc stage3.exe
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path stage3.exe) -or -not (Test-Path out.s)) { Fail "Stage 3 failed" }
    Move-Item out.s stage3.s -Force

    $h1 = (Get-FileHash stage1.s -Algorithm SHA256).Hash
    $h2 = (Get-FileHash stage2.s -Algorithm SHA256).Hash
    $h3 = (Get-FileHash stage3.s -Algorithm SHA256).Hash

    if ($h1 -eq $h2) {
        Write-Host "PASS  Bootstrap parity (stage1.s == stage2.s)" -ForegroundColor Green
    } else {
        Write-Host "INFO  stage1.s != stage2.s (expected if compiler.b diverged from bootstrap-c)" -ForegroundColor Yellow
    }

    if ($h2 -ne $h3) {
        Write-Host "FAIL  Fixed-point mismatch (stage2.s != stage3.s)" -ForegroundColor Red
        $lines2 = Get-Content stage2.s
        $lines3 = Get-Content stage3.s
        $max = [Math]::Max($lines2.Count, $lines3.Count)
        for ($i = 0; $i -lt $max; $i++) {
            $l2 = if ($i -lt $lines2.Count) { $lines2[$i] } else { "<EOF>" }
            $l3 = if ($i -lt $lines3.Count) { $lines3[$i] } else { "<EOF>" }
            if ($l2 -ne $l3) {
                Write-Host "      line $($i + 1) stage2.s: $l2" -ForegroundColor DarkGray
                Write-Host "      line $($i + 1) stage3.s: $l3" -ForegroundColor DarkGray
                break
            }
        }
        exit 1
    }
    Write-Host "PASS  Self-hosting fixed point verified (stage2.s == stage3.s)" -ForegroundColor Green

    Copy-Item stage3.exe bc.exe -Force
    Copy-Item stage0.exe a.exe -Force

    if (-not $KeepStages) {
        Remove-Item stage0.exe, stage1.exe, stage2.exe, stage3.exe, stage1.s, stage2.s, stage3.s -ErrorAction SilentlyContinue
    }
}
finally {
    Pop-Location
}

if (-not $SkipTests) {
    Write-Host ""
    Write-Host "[Tests] Running test suite against build\bc.exe..." -ForegroundColor Cyan
    & $runTests -Compiler (Join-Path $buildDir "bc.exe")
    if ($LASTEXITCODE -ne 0) { exit 1 }
}

Write-Host ""
Write-Host "Bootstrap complete: build\bc.exe" -ForegroundColor Green