param(
    [Parameter(Mandatory=$false, HelpMessage="Specific version (e.g., 1.0.1). If omitted, auto-increments the last tag.")]
    [string]$NewVersion,

    [Parameter(Mandatory=$false, HelpMessage="Which part to increment if auto-incrementing (Major, Minor, or Patch).")]
    [ValidateSet("Major", "Minor", "Patch")]
    [string]$Bump = "Patch"
)

# 1. Determine the new version if not explicitly provided
if (-not $NewVersion) {
    Write-Host "No version specified. Finding the latest tag to auto-increment..." -ForegroundColor Cyan

    # Fetch the latest tags from the remote repository to ensure we don't use an outdated local tag
    Write-Host "Syncing tags with remote..." -ForegroundColor DarkCyan
    git fetch origin --tags --quiet 2>$null

    $lastTag = git describe --tags --abbrev=0 2>$null

    if (-not $lastTag) {
        Write-Host "No previous tags found. Starting at 0.0.1." -ForegroundColor Yellow
        $NewVersion = "0.0.1"
    } else {
        $cleanTag = $lastTag -replace '^[vV]', ''
        $parts = $cleanTag -split '\.'

        if ($parts.Count -eq 3) {
            switch ($Bump) {
                "Major" { $parts[0] = [int]$parts[0] + 1; $parts[1] = 0; $parts[2] = 0 }
                "Minor" { $parts[1] = [int]$parts[1] + 1; $parts[2] = 0 }
                "Patch" { $parts[2] = [int]$parts[2] + 1 }
            }
            $NewVersion = $parts -join '.'
        } else {
            Write-Host "⚠️ Warning: Last tag '$lastTag' is not in standard X.Y.Z format. Defaulting to 0.0.1." -ForegroundColor Yellow
            $NewVersion = "0.0.1"
        }
    }
}

Write-Host "Preparing release for version: $NewVersion" -ForegroundColor Green

# 2. Define filename and check existence
$makefileName = "podkop-sub-fetch\Makefile"
if (-not (Test-Path $makefileName)) {
    Write-Host "Error: $makefileName not found in the current directory." -ForegroundColor Red
    exit 1
}

# Resolve the absolute path to avoid any relative path issues with Git or .NET methods
$makefilePath = (Resolve-Path $makefileName).Path

# 3. Handle UTF-8 Encoding strictly (No BOM)
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

# Read the file with explicit UTF-8 encoding using the resolved path
$content = [System.IO.File]::ReadAllText($makefilePath, [System.Text.Encoding]::UTF8)

# 4. Update PKG_VERSION and reset PKG_RELEASE
$content = $content -replace '(?m)^PKG_VERSION:=.*', "PKG_VERSION:=$NewVersion"
$content = $content -replace '(?m)^PKG_RELEASE:=.*', "PKG_RELEASE:=1"

# Write back with explicit UTF-8 (No BOM) using the resolved path
[System.IO.File]::WriteAllText($makefilePath, $content, $utf8NoBom)

# 5. Git operations using the resolved path
git add $makefilePath

# Check if there are actual changes to commit
$status = git status --porcelain $makefilePath
if (-not $status) {
    Write-Host "No changes detected in $makefileName. Version might already be $NewVersion." -ForegroundColor Yellow
} else {
    git commit -m "Release v$NewVersion"
}

# Check if tag already exists to prevent git errors
$tagExists = git tag -l "v$NewVersion"
if ($tagExists) {
    Write-Host "Warning: Tag 'v$NewVersion' already exists. Skipping tag creation and push." -ForegroundColor Yellow
} else {
    git tag -a "v$NewVersion" -m "Release v$NewVersion"
    git push origin HEAD --tags
    Write-Host "Successfully released v$NewVersion!" -ForegroundColor Green
}