# Build tree-sitter grammars with the zig cc shim.
#
# Emacs' own `treesit-install-language-grammar' is broken on Windows with
# this shim because it expects `.o' objects while zig emits `.obj'.  This
# script compiles each parser by hand, then links the shared library into
# ~/.astraea.d/tree-sitter (the directory Emacs searches first).
#
# Usage:
#   pwsh scripts/install-treesit-grammars.ps1                 # used languages
#   pwsh scripts/install-treesit-grammars.ps1 python rust     # just those
#   pwsh scripts/install-treesit-grammars.ps1 -All            # every recipe
#
# The recipe list is read from astraea-lang-registry.el, so this stays in
# sync with `astraea-treesit-grammar-urls'.
param(
  [switch]$All,
  [string]$Languages = "",
  [string]$AstraeaRepo = (Join-Path $HOME "Projects/astraea-emacs"),
  [string]$Out = (Join-Path $HOME ".astraea.d/tree-sitter")
)

$ErrorActionPreference = "Stop"

$emacs = Get-Command emacs -ErrorAction SilentlyContinue
if (-not $emacs) { throw "emacs not found on PATH" }
$cc = Join-Path $AstraeaRepo "bin/zig-cc.exe"
if (-not (Test-Path $cc)) { throw "zig cc shim not found: $cc" }

# Used by the user's projects; -All builds everything in the registry.
$default = @(
  "typescript", "tsx", "javascript", "python", "c", "cpp", "c-sharp",
  "java", "go", "rust", "css", "html", "json", "yaml", "toml", "bash",
  "dockerfile"
)
$wanted = if ($All) {
  $null
} elseif ($Languages) {
  $Languages -split "[\s,]+" | Where-Object { $_ }
} else {
  $default
}

# Ask Emacs for (lang url source-dir) so there is a single source of truth.
$dump = Join-Path $env:TEMP ("astraea-grammars-" + [guid]::NewGuid().ToString("N") + ".txt")
$script = Join-Path $env:TEMP ("astraea-grammars-" + [guid]::NewGuid().ToString("N") + ".el")
$repo = $AstraeaRepo -replace '\\', '/'
$dumpEl = $dump -replace '\\', '/'
@"
;; -*- lexical-binding: t -*-
(setq user-emacs-directory "$repo/")
(load (expand-file-name "early-init.el" user-emacs-directory) nil t)
(add-to-list 'load-path (expand-file-name "core" user-emacs-directory))
(require 'astraea-variables)
(require 'astraea-lang-registry)
(with-temp-file "$dumpEl"
  (dolist (pair astraea-treesit-grammar-urls)
    (let* ((spec (cdr pair))
           (url (if (stringp spec) spec (plist-get spec :url)))
           (dir (if (stringp spec) "src" (or (plist-get spec :source-dir) "src"))))
      (insert (format "%s\t%s\t%s\n" (car pair) url dir)))))
"@ | Set-Content -Path $script -Encoding utf8
& $emacs --batch --no-init-file -l $script | Out-Null
Remove-Item $script -Force -ErrorAction SilentlyContinue
if (-not (Test-Path $dump)) { throw "could not read grammar recipes from Emacs" }

$recipes = Get-Content $dump | Where-Object { $_ -match "`t" } | ForEach-Object {
  $parts = $_ -split "`t"
  [pscustomobject]@{ Lang = $parts[0]; Url = $parts[1]; Dir = $parts[2] }
}
Remove-Item $dump -Force

if ($wanted) { $recipes = $recipes | Where-Object { $wanted -contains $_.Lang } }
if (-not $recipes) { throw "no matching grammar recipes" }

New-Item -ItemType Directory -Force -Path $Out | Out-Null

foreach ($r in $recipes) {
  $work = Join-Path $env:TEMP ("astraea-ts-" + $r.Lang + "-" + [guid]::NewGuid().ToString("N"))
  Write-Host "==> $($r.Lang)" -ForegroundColor Cyan
  try {
    git clone --quiet --depth 1 $r.Url $work
    if ($LASTEXITCODE -ne 0) { throw "git clone failed" }

    $dir = Join-Path $work $r.Dir
    if (-not (Test-Path $dir)) { throw "source directory missing: $($r.Dir)" }

    Push-Location $dir
    try {
      Get-ChildItem *.o, *.obj -ErrorAction SilentlyContinue | Remove-Item -Force
      $objs = @()
      Get-ChildItem -File | Where-Object { $_.Extension -in ".c", ".cc", ".cpp" } | ForEach-Object {
        $obj = [IO.Path]::GetFileNameWithoutExtension($_.Name) + ".o"
        $extra = if ($_.Extension -in ".cc", ".cpp") { @("-x", "c++") } else { @() }
        & $cc -fPIC -c -I. @extra $_.Name -o $obj
        if ($LASTEXITCODE -ne 0) { throw "compile failed: $($_.Name)" }
        $objs += $obj
      }
      if (-not $objs) { throw "no C/C++ sources found in $dir" }

      $dll = "libtree-sitter-$($r.Lang).dll"
      & $cc -fPIC -shared -o $dll @objs
      if ($LASTEXITCODE -ne 0) { throw "link failed: $($r.Lang)" }
      Copy-Item $dll $Out -Force
      Write-Host "    installed $dll" -ForegroundColor Green
    } finally { Pop-Location }
  } catch {
    Write-Warning "$($r.Lang): $($_.Exception.Message)"
  } finally {
    Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
  }
}

Write-Host "Grammars installed in $Out" -ForegroundColor Green
