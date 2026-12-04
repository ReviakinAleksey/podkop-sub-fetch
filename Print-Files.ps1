param (
    # The target folder to scan. If omitted, defaults to the current working directory.
    [string]$Path = (Get-Location).Path,

    # Optional: Array of relative file paths to exclude via command line
    [string[]]$ExcludeFiles = @()
)

# ==========================================
# FIX: Force UTF-8 encoding for the console
# ==========================================
# This ensures the terminal correctly displays Russian and other non-ASCII characters
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8
# ==========================================

# ==========================================
# CONFIGURATION: Define excluded files here
# ==========================================
$ScriptExcludeFiles = @(
    ".out-code.txt",
    "Print-Files.ps1",
    "LICENSE",
    ".idea",
    ".gitignore"
    ".github/workflows/build.yml"
)
# ==========================================

# Combine the hardcoded script exclusions with any command-line parameter exclusions
$AllExcludes = @($ScriptExcludeFiles) + @($ExcludeFiles) | Where-Object { $_ }

# Resolve the absolute base path to ensure accurate relative path calculation
$basePath = (Resolve-Path $Path).Path

# Ensure the base path ends with a directory separator for clean substring extraction
$separator = [System.IO.Path]::DirectorySeparatorChar
if (-not $basePath.EndsWith($separator)) {
    $basePath += $separator
}

# Normalize all exclusion paths to use forward slashes for cross-platform matching
$normalizedExcludes = $AllExcludes | ForEach-Object { $_.Replace('\', '/') }

# Get all files recursively
$files = Get-ChildItem -Path $Path -File -Recurse

foreach ($file in $files) {
    # 1. Calculate the relative path
    $relativePath = $file.FullName.Substring($basePath.Length)

    # 2. Normalize the current file's relative path
    $normalizedRelPath = $relativePath.Replace('\', '/')

     # 3. Check if the file matches an excluded file OR is inside an excluded folder
     $isExcluded = $false
     foreach ($exclude in $normalizedExcludes) {
         # Exact match (handles specific files)
         if ($normalizedRelPath -eq $exclude) {
             $isExcluded = $true
             break
         }

         # Folder match (handles directories).
         # We append '/' to prevent partial name matches (e.g. 'src' won't match 'src_backup/file.txt')
         if ($normalizedRelPath.StartsWith("$exclude/", [System.StringComparison]::OrdinalIgnoreCase)) {
             $isExcluded = $true
             break
         }
     }

     if ($isExcluded) {
         continue # Skip this file
     }

    # 4. Print the relative path and the file content
    Write-Output "=== File: $relativePath ==="

    # FIX: Explicitly tell Get-Content to read the file as UTF-8
    Get-Content -Path $file.FullName -Encoding UTF8

    Write-Output "" # Add an empty line for readability between files
}