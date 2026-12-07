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
            Write-Host "Warning: Last tag '$lastTag' is not in standard X.Y.Z format. Defaulting to 0.0.1." -ForegroundColor Yellow
            $NewVersion = "0.0.1"
        }
    }
}

Write-Host "Preparing release for version: $NewVersion" -ForegroundColor Green

# 2. Define file paths
$makefileName = "podkop-sub-fetch\Makefile"
$readmeName = "README.MD"

if (-not (Test-Path $makefileName)) {
    Write-Host "Error: $makefileName not found in the current directory." -ForegroundColor Red
    exit 1
}

# Resolve the absolute paths to avoid any relative path issues with Git or .NET methods
$makefilePath = (Resolve-Path $makefileName).Path
$readmePath = (Resolve-Path $readmeName).Path

# 3. Handle UTF-8 Encoding strictly (No BOM)
$utf8NoBom = New-Object System.Text.UTF8Encoding $false

# 4. Update Makefile
$content = [System.IO.File]::ReadAllText($makefilePath, [System.Text.Encoding]::UTF8)
$content = $content -replace '(?m)^PKG_VERSION:=.*', "PKG_VERSION:=$NewVersion"
$content = $content -replace '(?m)^PKG_RELEASE:=.*', "PKG_RELEASE:=1"
[System.IO.File]::WriteAllText($makefilePath, $content, $utf8NoBom)
Write-Host "Updated $makefileName with PKG_VERSION:=$NewVersion and PKG_RELEASE:=1" -ForegroundColor Green

# 5. Update README.MD
if (Test-Path $readmePath) {
    $readmeContent = [System.IO.File]::ReadAllText($readmePath, [System.Text.Encoding]::UTF8)

    # Pattern to match the old curl command with any version
    $pattern = 'curl --output /tmp/podkop-fetch\.ipk -L "https://github\.com/ReviakinAleksey/podkop-sub-fetch/releases/download/v[\d\.]+/podkop-sub-fetch-[\d\.]+-r\d+\.apk"'

    # New curl command with the new version (includes the two spaces after -L as requested)
    $replacement = "curl --output /tmp/podkop-fetch.ipk -L  `"https://github.com/ReviakinAleksey/podkop-sub-fetch/releases/download/v$NewVersion/podkop-sub-fetch-$NewVersion-r1.apk`""

    if ($readmeContent -match $pattern) {
        $readmeContent = $readmeContent -replace $pattern, $replacement
        [System.IO.File]::WriteAllText($readmePath, $readmeContent, $utf8NoBom)
        Write-Host "Updated $readmeName with new version download link." -ForegroundColor Green
    } else {
        Write-Host "Warning: Could not find the expected curl command pattern in $readmeName. Skipping README update." -ForegroundColor Yellow
    }
} else {
    Write-Host "Warning: $readmeName not found. Skipping README update." -ForegroundColor Yellow
}

# 6. Git operations
git add $makefilePath $readmePath

# Check if there are actual changes to commit
$status = git status --porcelain $makefilePath $readmePath
if (-not $status) {
    Write-Host "No changes detected in $makefileName or $readmeName. Version might already be $NewVersion." -ForegroundColor Yellow
} else {
    git commit -m "Release v$NewVersion"
    Write-Host "Committed changes for v$NewVersion" -ForegroundColor Green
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