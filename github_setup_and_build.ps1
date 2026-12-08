param(
    [string]$RepoOwner = "qpvale34",
    [string]$RepoName = "Nanogram",
    [switch]$Public
)

$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-Step($msg) {
    Write-Host "`n==> $msg" -ForegroundColor Cyan
}

function Assert-LastExit($context) {
    if ($LASTEXITCODE -ne 0) {
        throw "HATA ($context) - Cikis kodu: $LASTEXITCODE"
    }
}

try {
    # Yonetici olarak calistirildiginda System32'ye dusmeyi engelle
    Set-Location $PSScriptRoot

    if (-not (Test-Path "pubspec.yaml")) {
        throw "Bu klasorde pubspec.yaml bulunamadi! Scripti Flutter projesinin kok dizinine kaydedip calistirin."
    }

    # 0. Git ve GitHub CLI (gh) kontrolu ve gerekirse otomatik kurulum
    Write-Step "0/6 - Git ve GitHub CLI (gh) kontrol ediliyor..."
    if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
        Write-Host "Git bulunamadi, winget ile kuruluyor..." -ForegroundColor Yellow
        winget install -e --id Git.Git --accept-package-agreements --accept-source-agreements
        Assert-LastExit "Git kurulumu"
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            $gitBin = "C:\Program Files\Git\cmd"
            if (Test-Path $gitBin) { $env:Path += ";$gitBin" }
        }
    }

    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
        Write-Host "GitHub CLI (gh) bulunamadi, winget ile kuruluyor..." -ForegroundColor Yellow
        winget install -e --id GitHub.cli --accept-package-agreements --accept-source-agreements
        Assert-LastExit "GitHub CLI kurulumu"
        $env:Path = [System.Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path", "User")
        if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
            $ghBin = "C:\Program Files\GitHub CLI"
            if (Test-Path $ghBin) { $env:Path += ";$ghBin" }
        }
    }

    # 1. GitHub hesabina giris (Free account)
    Write-Step "1/6 - GitHub hesabina giris kontrol ediliyor..."
    gh auth status 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "Tarayici uzerinden GitHub girisi aciliyor..." -ForegroundColor Yellow
        gh auth login --web --git-protocol https --hostname github.com
        Assert-LastExit "gh auth login"
    }
    gh auth setup-git 2>$null | Out-Null
    $GhUser = (gh api user --jq .login 2>$null).Trim()
    if (-not $GhUser) {
        throw "Aktif GitHub kullanici adi alinamadi."
    }
    Write-Host "Giris yapilan GitHub hesabi: $GhUser" -ForegroundColor Green

    # 2. .github/workflows/build-android-apk.yml dosyasini olustur
    Write-Step "2/6 - .github\workflows\build-android-apk.yml olusturuluyor..."
    $WorkflowDir = Join-Path $PSScriptRoot ".github\workflows"
    if (-not (Test-Path $WorkflowDir)) {
        New-Item -ItemType Directory -Path $WorkflowDir -Force | Out-Null
    }
    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $WorkflowYaml = @'
name: Build Android Release APK

on:
  workflow_dispatch:

jobs:
  build-apk:
    runs-on: ubuntu-latest
    timeout-minutes: 30

    steps:
      - name: Free disk space
        run: |
          df -h
          sudo rm -rf /usr/share/dotnet /opt/ghc /usr/local/share/boost /opt/hostedtoolcache/CodeQL /usr/local/.ghcup
          sudo apt-get clean
          df -h

      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up Java 21
        uses: actions/setup-java@v4
        with:
          distribution: 'temurin'
          java-version: '21'

      - name: Set up Gradle cache
        uses: gradle/actions/setup-gradle@v4

      - name: Cache Pub dependencies
        uses: actions/cache@v4
        with:
          path: ~/.pub-cache
          key: ${{ runner.os }}-pub-${{ hashFiles('**/pubspec.lock') }}
          restore-keys: |
            ${{ runner.os }}-pub-

      - name: Set up Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: '3.47.0'
          channel: 'stable'
          cache: true

      - name: Install dependencies
        run: |
          flutter --version
          flutter pub get

      - name: Analyze & Test
        run: |
          flutter analyze
          flutter test

      - name: Configure Gradle for Linux CI
        run: |
          if [ -f android/gradle.properties ]; then
            sed -i '/^org\.gradle\.java\.home=/d' android/gradle.properties
            sed -i '/^org\.gradle\.jvmargs=/d' android/gradle.properties
            sed -i '/^org\.gradle\.caching=/d' android/gradle.properties
            sed -i '/^org\.gradle\.parallel=/d' android/gradle.properties
            echo "org.gradle.java.home=$JAVA_HOME" >> android/gradle.properties
            echo "org.gradle.jvmargs=-Xmx4096M -XX:MaxMetaspaceSize=1024M -Dfile.encoding=UTF-8" >> android/gradle.properties
            echo "org.gradle.caching=true" >> android/gradle.properties
            echo "org.gradle.parallel=true" >> android/gradle.properties
          fi

      - name: Build Android Release APK (arm64 + obfuscate)
        run: flutter build apk --release --target-platform android-arm64 --obfuscate --split-debug-info=build/symbols

      - name: Archive debug symbols
        run: cd build && zip -r symbols.zip symbols

      - name: Upload APK and debug symbols
        uses: actions/upload-artifact@v4
        with:
          name: android-release-apk
          path: |
            build/app/outputs/flutter-apk/app-release.apk
            build/symbols.zip
          retention-days: 14
'@
    $WorkflowYaml = ($WorkflowYaml -replace "`r`n", "`n").TrimEnd() + "`n"
    $WorkflowPath = Join-Path $WorkflowDir "build-android-apk.yml"
    [System.IO.File]::WriteAllText($WorkflowPath, $WorkflowYaml, $Utf8NoBom)
    Write-Host "Workflow yazildi: $WorkflowPath" -ForegroundColor Green

    # 3. Git repo/remote hazirla, commit ve push
    Write-Step "3/6 - Git deposu ve GitHub remote ayarlaniyor..."
    if (-not (Test-Path ".git")) {
        git init -b main
        Assert-LastExit "git init"
    }

    $GitName = (git config user.name 2>$null)
    if ([string]::IsNullOrWhiteSpace($GitName)) {
        git config user.name "$GhUser"
    }
    $GitEmail = (git config user.email 2>$null)
    if ([string]::IsNullOrWhiteSpace($GitEmail)) {
        git config user.email "$GhUser@users.noreply.github.com"
    }

    $CurrentBranch = (git branch --show-current 2>$null).Trim()
    if ([string]::IsNullOrWhiteSpace($CurrentBranch)) {
        $CurrentBranch = "main"
    }

    if ([string]::IsNullOrWhiteSpace($RepoName)) {
        $FolderName = Split-Path $PSScriptRoot -Leaf
        $RepoName = ($FolderName.ToLower() -replace '[^a-z0-9_-]', '-').Trim('-')
        if ([string]::IsNullOrWhiteSpace($RepoName)) {
            $RepoName = "flutter-app"
        }
    }

    if ([string]::IsNullOrWhiteSpace($RepoOwner)) {
        $EffectiveOwner = $GhUser
    } else {
        $EffectiveOwner = $RepoOwner.Trim()
    }
    $TargetRepoFull = "$EffectiveOwner/$RepoName"
    $TargetRemoteUrl = "https://github.com/$TargetRepoFull.git"

    $RemoteUrl = (git remote get-url origin 2>$null)
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($RemoteUrl)) {
        $VisFlag = if ($Public) { "--public" } else { "--private" }
        gh repo view $TargetRepoFull --json nameWithOwner 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Repo zaten mevcut ($TargetRepoFull), origin URL ekleniyor..." -ForegroundColor Yellow
            git remote add origin $TargetRemoteUrl
            Assert-LastExit "git remote add origin"
        } else {
            Write-Host "GitHub reposu olusturuluyor ($TargetRepoFull, $VisFlag)..." -ForegroundColor Yellow
            gh repo create $TargetRepoFull $VisFlag --source=. --remote=origin
            if ($LASTEXITCODE -ne 0) {
                Write-Host "Repo zaten mevcut olabilir, origin URL ekleniyor..." -ForegroundColor Yellow
                git remote add origin $TargetRemoteUrl
                Assert-LastExit "git remote add origin"
            }
        }
    } else {
        $NormCurrent = ($RemoteUrl.Trim() -replace '\.git$', '').ToLower()
        $NormTarget = ($TargetRemoteUrl -replace '\.git$', '').ToLower()
        if ($NormCurrent -ne $NormTarget) {
            Write-Host "Mevcut origin ($RemoteUrl) hedef repo ($TargetRemoteUrl) ile guncelleniyor..." -ForegroundColor Yellow
            git remote set-url origin $TargetRemoteUrl
            Assert-LastExit "git remote set-url origin"
        } else {
            Write-Host "Mevcut origin kullaniliyor: $RemoteUrl" -ForegroundColor Green
        }
    }

    git add -A
    Assert-LastExit "git add"
    $Changes = git status --porcelain
    if (-not [string]::IsNullOrWhiteSpace($Changes)) {
        git commit -m "chore: configure and trigger GitHub Actions APK build"
        Assert-LastExit "git commit"
    }

    Write-Host "Kodlar GitHub'a gonderiliyor (branch: $CurrentBranch)..." -ForegroundColor Yellow
    git push -u origin $CurrentBranch
    Assert-LastExit "git push"

    # 4. Workflow'u tetikle
    Write-Step "4/6 - GitHub Actions workflow tetikleniyor..."
    $RepoFull = (gh repo view $TargetRepoFull --json nameWithOwner --jq '.nameWithOwner' 2>$null)
    if ($null -ne $RepoFull) { $RepoFull = $RepoFull.Trim() }
    if ([string]::IsNullOrWhiteSpace($RepoFull)) {
        $RepoFull = $TargetRepoFull
    }

    function Get-BuildWorkflowId([string]$Repo) {
        $json = (gh api "repos/$Repo/actions/workflows" 2>$null) -join "`n"
        if ([string]::IsNullOrWhiteSpace($json)) { return $null }
        try {
            $wf = ($json | ConvertFrom-Json).workflows | Where-Object { $_.path -eq ".github/workflows/build-android-apk.yml" } | Select-Object -First 1
            if ($wf -and $wf.id) { return [string]$wf.id }
        } catch {}
        return $null
    }

    $WorkflowId = $null
    for ($i = 0; $i -lt 5; $i++) {
        Start-Sleep -Seconds 3
        $WorkflowId = Get-BuildWorkflowId $RepoFull
        if (-not [string]::IsNullOrWhiteSpace($WorkflowId)) {
            $WorkflowId = $WorkflowId.Trim()
            break
        }
    }

    if ([string]::IsNullOrWhiteSpace($WorkflowId)) {
        Write-Host "Workflow GitHub tarafinda indeksleniyor (ek push)..." -ForegroundColor Yellow
        $SyncHeader = "# synced: $([DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ'))"
        $SyncedYaml = $SyncHeader + "`n" + ($WorkflowYaml -replace '^# synced:[^\n]*\n', '')
        [System.IO.File]::WriteAllText($WorkflowPath, $SyncedYaml, $Utf8NoBom)
        git add .github/workflows/build-android-apk.yml
        Assert-LastExit "git add (reindex)"
        git commit -m "chore: register build-android-apk workflow"
        Assert-LastExit "git commit (reindex)"
        git push origin $CurrentBranch
        Assert-LastExit "git push (reindex)"

        for ($i = 0; $i -lt 8; $i++) {
            Start-Sleep -Seconds 3
            $WorkflowId = Get-BuildWorkflowId $RepoFull
            if (-not [string]::IsNullOrWhiteSpace($WorkflowId)) {
                $WorkflowId = $WorkflowId.Trim()
                break
            }
        }
    }

    if ([string]::IsNullOrWhiteSpace($WorkflowId)) {
        throw "build-android-apk.yml workflow'u GitHub Actions tarafinda gorunmedi. GitHub repo > Actions sekmesini kontrol edin."
    }

    $TargetSha = (git rev-parse HEAD 2>$null)
    if ($null -ne $TargetSha) { $TargetSha = $TargetSha.Trim() }
    $PrevRunId = ""
    try {
        $prevJson = (gh run list --repo $RepoFull --workflow $WorkflowId --branch $CurrentBranch --limit 1 --json databaseId 2>$null) -join "`n"
        if (-not [string]::IsNullOrWhiteSpace($prevJson)) {
            $parsedPrev = $prevJson | ConvertFrom-Json
            $prevArr = if ($parsedPrev -is [System.Array]) { $parsedPrev } elseif ($null -ne $parsedPrev) { @($parsedPrev) } else { @() }
            if ($prevArr.Count -gt 0 -and $prevArr[0].databaseId) {
                $PrevRunId = [string]$prevArr[0].databaseId
            }
        }
    } catch {}

    gh workflow run $WorkflowId --repo $RepoFull --ref $CurrentBranch
    Assert-LastExit "gh workflow run"

    # 5. Calisan build ID'sini bul ve canli izle
    Write-Step "5/6 - Build baslatildi, canli izleniyor..."
    $RunId = $null
    for ($i = 0; $i -lt 20; $i++) {
        Start-Sleep -Seconds 3
        try {
            $runsJson = (gh run list --repo $RepoFull --workflow $WorkflowId --branch $CurrentBranch --limit 5 --json "databaseId,headSha" 2>$null) -join "`n"
            if (-not [string]::IsNullOrWhiteSpace($runsJson)) {
                $parsedRuns = $runsJson | ConvertFrom-Json
                $runsArr = if ($parsedRuns -is [System.Array]) { $parsedRuns } elseif ($null -ne $parsedRuns) { @($parsedRuns) } else { @() }
                foreach ($r in $runsArr) {
                    $rid = [string]$r.databaseId
                    $rsha = [string]$r.headSha
                    if (-not [string]::IsNullOrWhiteSpace($rid) -and $rid -ne $PrevRunId -and ([string]::IsNullOrWhiteSpace($TargetSha) -or $rsha -eq $TargetSha)) {
                        $RunId = $rid
                        break
                    }
                }
            }
        } catch {}
        if (-not [string]::IsNullOrWhiteSpace($RunId)) {
            break
        }
    }
    if ([string]::IsNullOrWhiteSpace($RunId)) {
        throw "Tetiklenen yeni GitHub Actions run ID alinamadi. Repo Actions sekmesini kontrol edin."
    }

    $RunUrl = (gh run view $RunId --repo $RepoFull --json url --jq '.url' 2>$null).Trim()
    Write-Host "Build Commit: $TargetSha" -ForegroundColor Green
    Write-Host "Build Linki : $RunUrl" -ForegroundColor Yellow
    gh run watch $RunId --repo $RepoFull --exit-status
    Assert-LastExit "gh run watch"

    # 6. Uretilen APK ve sembolleri indir ve klasoru ac
    Write-Step "6/6 - APK ve debug sembolleri indiriliyor..."
    $OutDir = Join-Path $PSScriptRoot "github_builds\run-$RunId"
    if (-not (Test-Path $OutDir)) {
        New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
    }
    gh run download $RunId --repo $RepoFull --name android-release-apk --dir "$OutDir"
    Assert-LastExit "gh run download"

    Write-Host "`nISLEM TAMAMLANDI!" -ForegroundColor Green
    Write-Host "APK ve Semboller: $OutDir" -ForegroundColor Yellow
    Start-Process explorer.exe $OutDir
}
catch {
    Write-Host "`n[HATA] $($_.Exception.Message)" -ForegroundColor Red
}
finally {
    Write-Host ""
    Read-Host "Pencereyi kapatmak icin Enter'a basin"
}
