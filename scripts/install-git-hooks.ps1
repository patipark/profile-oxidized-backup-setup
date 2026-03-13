$ErrorActionPreference = 'Stop'

$root = (git rev-parse --show-toplevel 2>$null)
if (-not $root) {
  $root = (Get-Location).Path
}
Set-Location $root

git config core.hooksPath .githooks

Write-Host "Installed git hooks path: .githooks"
Write-Host "pre-push hook is active."
