#!/usr/bin/env pwsh
# Opens this repo's docs/ folder in the browser as the site it is published as, reloading as files are saved.
# The site template is the service-docs repo, kept in a clone under your profile and updated on each run.
# Requires: PowerShell 7+, git, gh (authenticated), node.

#Requires -Version 7.0
[CmdletBinding()]
param(
    [int]$Port = 4321
)

$ErrorActionPreference = 'Stop'

$repo = (git -C $PSScriptRoot rev-parse --show-toplevel).Trim()
$clone = Join-Path $HOME '.service-docs'

if (Test-Path $clone) {
    git -C $clone pull --quiet --ff-only
} else {
    gh repo clone StottHoare/service-docs $clone -- --quiet
}
if ($LASTEXITCODE -ne 0) { throw 'Could not get the service-docs repo.' }

Push-Location (Join-Path $clone 'template')
try {
    # Install again only when the template's dependencies have changed.
    $lock = (Get-FileHash package-lock.json).Hash
    $stamp = 'node_modules/.installed-for'
    if (-not (Test-Path $stamp) -or (Get-Content $stamp) -ne $lock) {
        npm ci
        if ($LASTEXITCODE -ne 0) { throw 'npm ci failed.' }
        Set-Content $stamp $lock
    }

    $env:REPO_DIR = $repo
    $env:ASTRO_TELEMETRY_DISABLED = '1'
    node service.mjs link | Out-Null
    if ($LASTEXITCODE -ne 0) { throw 'Could not link the docs folder.' }
    npx astro dev --port $Port --open
} finally {
    Pop-Location
}
