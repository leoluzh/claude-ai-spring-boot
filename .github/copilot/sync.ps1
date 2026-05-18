<#
PowerShell sync script to copy agents and skills from .claude into .github/copilot
and adapt internal references from ".claude" to ".github/copilot".

Run in repository root (PowerShell):
    ./.github/copilot/sync.ps1
#>

$root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $root

$sourceRoot = Join-Path $root "..\..\..\..\.claude"
# The script runs from .github/copilot, so sourceRoot above resolves to the repo .claude folder
# Compute absolute paths robustly
$repoRoot = Resolve-Path "..\..\.."  # go up from .github/copilot to repo root
$repoRoot = $repoRoot.Path
$source = Join-Path $repoRoot ".claude"
$dest = Join-Path $repoRoot ".github\copilot"

Write-Host "Repo root: $repoRoot"
Write-Host "Copying from: $source"
Write-Host "Destination: $dest"

# Ensure dest directories
New-Item -ItemType Directory -Path $dest -Force | Out-Null

# Copy agents and skills folders if present
$itemsToCopy = @("agents","skills")
foreach ($item in $itemsToCopy) {
    $s = Join-Path $source $item
    $d = Join-Path $dest $item
    if (Test-Path $s) {
        Write-Host "Copying $s -> $d"
        Copy-Item -Path $s -Destination $d -Recurse -Force
    } else {
        Write-Host "Source not found: $s"
    }
}

# Replace occurrences of ".claude" with ".github/copilot" in text files
$textFileExtensions = @('*.md','*.yml','*.yaml','*.json','*.txt')
foreach ($ext in $textFileExtensions) {
    Get-ChildItem -Path $dest -Recurse -Filter $ext -File -ErrorAction SilentlyContinue | ForEach-Object {
        $path = $_.FullName
        try {
            $content = Get-Content -Raw -ErrorAction Stop $path
            if ($content -match "\.claude") {
                $new = $content -replace '\.claude', '.github/copilot'
                Set-Content -LiteralPath $path -Value $new -Force
                Write-Host "Patched: $path"
            }
        } catch {
            Write-Host "Warning: failed to process $path - $_"
        }
    }
}

Write-Host "Sync complete. Review changes and commit .github/copilot if OK."

