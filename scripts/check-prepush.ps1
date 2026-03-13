$ErrorActionPreference = 'Stop'

$root = (git rev-parse --show-toplevel 2>$null)
if (-not $root) {
  $root = (Get-Location).Path
}
Set-Location $root

Write-Host "[pre-push] Running placeholder/secret checks..."

$required = @(
  @{ File = 'README.md'; Token = 'YOUR_NMS_API_TOKEN' },
  @{ File = 'README.md'; Token = 'YOUR_GITHUB_TOKEN' },
  @{ File = 'README.md'; Token = 'YOUR_OXIDIZED_HOST' },
  @{ File = 'oxidized-setup/oxidized/config'; Token = 'YOUR_NMS_API_TOKEN' },
  @{ File = 'oxidized-setup/oxidized/config'; Token = 'YOUR_GITHUB_TOKEN' },
  @{ File = 'oxidized-setup/oxidized/config'; Token = 'YOUR_NMS_DOMAIN' },
  @{ File = 'oxidized-setup/setup.sh'; Token = 'YOUR_GITHUB_ORG' },
  @{ File = 'oxidized-setup/setup.sh'; Token = 'YOUR_GITHUB_REPO' },
  @{ File = 'oxidized-setup/setup.sh'; Token = 'YOUR_GIT_EMAIL' },
  @{ File = 'oxidized-setup/oxidized-stack.yml'; Token = 'YOUR_NMS_DOMAIN' },
  @{ File = 'oxidized-setup/oxidized-stack.yml'; Token = 'YOUR_NMS_SERVER_IP' },
  @{ File = 'oxidized-custom/scripts/smc_backup.py'; Token = 'YOUR_SWITCH_PASSWORD' },
  @{ File = 'oxidized-custom/scripts/er7206_backup.py'; Token = 'YOUR_SWITCH_PASSWORD' }
)

$missing = $false
foreach ($item in $required) {
  if (-not (Test-Path $item.File)) {
    Write-Host "[ERROR] Missing file: $($item.File)" -ForegroundColor Red
    $missing = $true
    continue
  }

  $hasToken = Select-String -Path $item.File -Pattern [regex]::Escape($item.Token) -Quiet
  if (-not $hasToken) {
    Write-Host "[ERROR] Expected placeholder '$($item.Token)' not found in $($item.File)" -ForegroundColor Red
    $missing = $true
  }
}

if ($missing) {
  Write-Host "[FAIL] Placeholder check failed. Keep repository files sanitized with YOUR_* placeholders." -ForegroundColor Red
  exit 1
}

$secretRegex = 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|X-Auth-Token:\s*[A-Fa-f0-9]{16,}|AKIA[0-9A-Z]{16}|BEGIN (RSA|OPENSSH|PRIVATE) KEY'
$secretHits = git grep -nE $secretRegex -- . ':!.env.example' 2>$null
if ($LASTEXITCODE -eq 0 -and $secretHits) {
  Write-Host "[FAIL] Potential secret(s) detected in tracked files:" -ForegroundColor Red
  $secretHits | ForEach-Object { Write-Host $_ }
  exit 1
}

$trackedEnv = git ls-files --error-unmatch .env 2>$null
if ($LASTEXITCODE -eq 0 -and $trackedEnv) {
  Write-Host "[FAIL] .env is tracked by git. Remove it from index before push." -ForegroundColor Red
  Write-Host "       git rm --cached .env"
  exit 1
}

Write-Host "[pre-push] OK: no risky secrets found, placeholders still intact." -ForegroundColor Green
