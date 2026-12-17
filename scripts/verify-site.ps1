$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$failures = New-Object System.Collections.Generic.List[string]
$checks = 0

function Assert-True($cond, $msg) {
  $script:checks++
  if (-not $cond) {
    $script:failures.Add("FAIL: $msg")
    Write-Host "[FAIL] $msg" -ForegroundColor Red
  } else {
    Write-Host "[PASS] $msg" -ForegroundColor Green
  }
}

$introPages = @(
  "index.html",
  "grading/index.html",
  "wrong-answer/index.html",
  "pet/index.html",
  "family/index.html",
  "safety/index.html",
  "faq/index.html"
)
$legalPages = @("privacy.html", "terms.html")
$allPages = $introPages + $legalPages

# 1. Required files exist & pre-launch exclusions
foreach ($rel in $allPages) {
  $full = Join-Path $root ($rel -replace "/", "\")
  Assert-True (Test-Path $full) "Page exists: $rel"
}
foreach ($asset in @("assets/styles.css", "assets/site-config.js", "assets/og-image.png", "assets/icon-192.png", "assets/icon-512.png", "assets/favicon.ico", "favicon.ico")) {
  $full = Join-Path $root ($asset -replace "/", "\")
  Assert-True (Test-Path $full) "Asset exists: $asset"
}
Assert-True (-not (Test-Path (Join-Path $root "robots.txt"))) "robots.txt not added yet (pre-launch private rule)"
Assert-True (-not (Test-Path (Join-Path $root "sitemap.xml"))) "sitemap.xml not added yet (pre-launch private rule)"

# 2. Launch switch check
$configPath = Join-Path $root "assets\site-config.js"
$configText = [System.IO.File]::ReadAllText($configPath, [System.Text.Encoding]::UTF8)
Assert-True ($configText -match 'const STORE_LIVE = false;') "site-config.js defaults STORE_LIVE = false"
Assert-True ($configText -match 'https://play\.google\.com/store/apps/details\?id=kr\.co\.harual\.app') "site-config.js contains exact Play Store URL"

# 3. Per-page metadata, noindex, forbidden patterns, and link integrity
$totalLinksChecked = 0
$brokenLinks = New-Object System.Collections.Generic.List[string]

foreach ($rel in $allPages) {
  $full = Join-Path $root ($rel -replace "/", "\")
  $html = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
  $pageDir = Split-Path -Parent $full

  # noindex rules
  if ($introPages -contains $rel) {
    Assert-True ($html -match '<meta\s+name="robots"\s+content="noindex,\s*nofollow">') "noindex set on $rel"
  } else {
    Assert-True (-not ($html -match 'noindex')) "No noindex on public legal page $rel"
  }

  # Core meta tags
  Assert-True ($html -match '<title>[^<]+</title>') "Title present on $rel"
  Assert-True ($html -match '<meta\s+name="description"\s+content="[^"]+">') "Meta description present on $rel"
  Assert-True ($html -match '<link\s+rel="canonical"\s+href="https://harual\.co\.kr/[^"]*">') "Canonical URL present on $rel"
  Assert-True ($html -match '<meta\s+property="og:title"\s+content="[^"]+">') "og:title present on $rel"
  Assert-True ($html -match '<meta\s+property="og:description"\s+content="[^"]+">') "og:description present on $rel"
  Assert-True ($html -match '<meta\s+property="og:url"\s+content="https://harual\.co\.kr/[^"]*">') "og:url present on $rel"
  Assert-True ($html -match '<meta\s+property="og:image"\s+content="https://harual\.co\.kr/assets/og-image\.png">') "og:image present on $rel"

  # Forbidden patterns
  Assert-True (-not ($html -match 'aggregateRating')) "No aggregateRating on $rel"
  Assert-True (-not ($html -match '<form\b')) "No email/signup <form> on $rel"
  Assert-True (-not ($html -match 'type="email"')) "No email input on $rel"
  Assert-True (-not ($html -match '별점|후기\s*\d|리뷰\s*\d|다운로드\s*\d')) "No fabricated review/rating/download numbers on $rel"

  # Relative link & asset check
  $matches = [regex]::Matches($html, '(?:href|src)="([^"]+)"')
  foreach ($m in $matches) {
    $target = $m.Groups[1].Value
    if ($target -match '^(https?://|mailto:|tel:|#|data:)') {
      continue
    }
    $clean = ($target -split '#')[0]
    $clean = ($clean -split '\?')[0]
    if ([string]::IsNullOrWhiteSpace($clean)) { continue }

    $totalLinksChecked++
    $resolved = if ($clean.StartsWith("/")) {
      Join-Path $root ($clean.TrimStart("/") -replace "/", "\")
    } else {
      [System.IO.Path]::GetFullPath((Join-Path $pageDir ($clean -replace "/", "\")))
    }

    if ($clean.EndsWith("/") -or (Test-Path $resolved -PathType Container)) {
      $resolved = Join-Path $resolved "index.html"
    }
    if (-not (Test-Path $resolved -PathType Leaf)) {
      $brokenLinks.Add("$rel -> $target (missing: $resolved)")
    }
  }
}

Assert-True ($brokenLinks.Count -eq 0) "All $totalLinksChecked local links & asset paths resolve cleanly"
if ($brokenLinks.Count -gt 0) {
  $brokenLinks | ForEach-Object { Write-Host "  Broken: $_" -ForegroundColor Yellow }
}

# 4. Home page specific checks
$homeHtml = [System.IO.File]::ReadAllText((Join-Path $root "index.html"), [System.Text.Encoding]::UTF8)
Assert-True ($homeHtml -match '<h1[^>]*>숙제 채점과 오답노트, 하루알</h1>') "Home H1 matches exact requirement"
Assert-True ($homeHtml -match 'data-store-href="https://play\.google\.com/store/apps/details\?id=kr\.co\.harual\.app"') "Home CTA carries exact Play Store URL"
Assert-True ($homeHtml -match '출시 준비 중') "Home displays pre-launch status"

# Visible text length on Home (strip style, script, head, tags)
$bodyMatch = [regex]::Match($homeHtml, '(?s)<main[^>]*>(.*?)</main>')
$mainPlain = [regex]::Replace($bodyMatch.Groups[1].Value, '(?s)<(script|style|svg)\b[^>]*>.*?</\1>', ' ')
$mainPlain = [regex]::Replace($mainPlain, '<[^>]+>', ' ')
$mainPlain = [regex]::Replace($mainPlain, '\s+', ' ').Trim()
$charCount = $mainPlain.Length
Assert-True ($charCount -ge 2000) "Home <main> plain text length >= 2,000 chars (actual: $charCount)"

# JSON-LD validation on Home
$ldMatch = [regex]::Match($homeHtml, '(?s)<script type="application/ld\+json">(.*?)</script>')
Assert-True ($ldMatch.Success) "Home JSON-LD block exists"
if ($ldMatch.Success) {
  $ldObj = $ldMatch.Groups[1].Value | ConvertFrom-Json
  $types = $ldObj.'@graph' | ForEach-Object { $_.'@type' }
  Assert-True ($types -contains "Organization") "Home JSON-LD includes Organization"
  Assert-True ($types -contains "WebSite") "Home JSON-LD includes WebSite"
  Assert-True ($types -contains "SoftwareApplication") "Home JSON-LD includes SoftwareApplication"
  $appNode = $ldObj.'@graph' | Where-Object { $_.'@type' -eq "SoftwareApplication" }
  Assert-True ($appNode.operatingSystem -eq "Android") "SoftwareApplication operatingSystem is Android"
  Assert-True ($appNode.downloadUrl -eq "https://play.google.com/store/apps/details?id=kr.co.harual.app") "SoftwareApplication downloadUrl matches package"
  Assert-True ($null -eq $appNode.aggregateRating) "SoftwareApplication has no aggregateRating"
}

# 5. FAQ checks
$faqHtml = [System.IO.File]::ReadAllText((Join-Path $root "faq\index.html"), [System.Text.Encoding]::UTF8)
$faqCount = ([regex]::Matches($faqHtml, '<details class="faq-item"')).Count
Assert-True ($faqCount -ge 10) "FAQ page has >= 10 Q&As (actual: $faqCount)"
Assert-True (($faqHtml -match '아이 모드') -and ($faqHtml -match '부모 PIN')) "FAQ answers parent-phone-only mode from harual-design-v3"
Assert-True (($faqHtml -match '9,900') -and ($faqHtml -match '99,000')) "FAQ includes confirmed Pro pricing (2차)"
Assert-True ($faqHtml -match 'iOS') "FAQ clarifies Android-only / no iOS"

# 6. Legal page preservation checks
$privacyHtml = [System.IO.File]::ReadAllText((Join-Path $root "privacy.html"), [System.Text.Encoding]::UTF8)
Assert-True (($privacyHtml -match '하루알') -and ($privacyHtml -match '지엠코퍼레이션') -and ($privacyHtml -match '356-61-00919')) "privacy.html retains app name, company name, and business ID"
$termsHtml = [System.IO.File]::ReadAllText((Join-Path $root "terms.html"), [System.Text.Encoding]::UTF8)
Assert-True (($termsHtml -match '제14조') -and ($termsHtml -match '지엠코퍼레이션')) "terms.html retains full legal clauses"

Write-Host ""
Write-Host "=== Summary: $checks checks run, $($failures.Count) failed, $totalLinksChecked local links verified ===" -ForegroundColor Cyan
if ($failures.Count -gt 0) {
  exit 1
}
exit 0
