#Requires -Version 5.1
<#
.SYNOPSIS
Link native Windows configs to this checkout. Run as the developer account.
.EXAMPLE
.\setup-windows.ps1 -WhatIf
.EXAMPLE
.\setup-windows.ps1 -Package psmux -Install
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('nvim', 'psmux')]
    [string[]] $Package = @('nvim', 'psmux'),

    # Also install missing applications via WinGet. Never upgrade existing tools.
    [switch] $Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this script on Windows.' }

$links = [ordered]@{}
$apps = [ordered]@{}
if ('nvim' -in $Package) {
    $links[(Join-Path $env:LOCALAPPDATA 'nvim')] = 'nvim\.config\nvim'
    $apps['nvim.exe'] = 'Neovim.Neovim'
}
if ('psmux' -in $Package) {
    # These take precedence over ~/.config/psmux/psmux.conf.
    if ($env:PSMUX_CONFIG_FILE) { throw 'Review PSMUX_CONFIG_FILE before linking psmux.' }
    foreach ($name in '.psmux.conf', '.psmuxrc', '.tmux.conf') {
        $path = Join-Path $env:USERPROFILE $name
        if (Get-Item -LiteralPath $path -Force -ErrorAction SilentlyContinue) {
            throw "Existing $path would override psmux.conf. Reconcile it first."
        }
    }
    $links[(Join-Path $env:USERPROFILE '.config\psmux')] = 'psmux\.config\psmux'
    $apps['pwsh.exe'] = 'Microsoft.PowerShell'
    $apps['nvim.exe'] = 'Neovim.Neovim' # scrollback viewer
    $apps['psmux.exe'] = 'marlocarlo.psmux'
}

# Check every destination before installing software or creating links.
$pending = [ordered]@{}
foreach ($dest in $links.Keys) {
    $src = Join-Path $PSScriptRoot $links[$dest]
    if (!(Test-Path -LiteralPath $src -PathType Container)) { throw "Missing $src" }
    $existing = Get-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
    if (!$existing) {
        $pending[$dest] = $src
    } elseif ($existing.LinkType -eq 'Junction' -and $src -in $existing.Target) {
        Write-Host "Keeping $dest -> $src"
    } else {
        throw "Refusing to replace $dest. Back it up and reconcile it first."
    }
}

$installed = $false
foreach ($exe in $apps.Keys) {
    if (Get-Command $exe -CommandType Application -ErrorAction SilentlyContinue) { continue }
    $id = $apps[$exe]
    if (!$Install) {
        Write-Warning "$exe is missing from PATH. Use -Install to install $id."
    } elseif ($PSCmdlet.ShouldProcess($id, 'Install with WinGet')) {
        & winget.exe install --id $id --exact --source winget --no-upgrade
        if ($LASTEXITCODE -ne 0) { throw "WinGet failed for $id ($LASTEXITCODE). Check winget list and PATH." }
        $installed = $true
    }
}

foreach ($dest in $pending.Keys) {
    $src = $pending[$dest]
    if ($PSCmdlet.ShouldProcess($dest, "Create junction to $src")) {
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($dest))
        New-Item -ItemType Junction -Path $dest -Target $src | Out-Null
        Write-Host "Linked $dest -> $src"
    }
}
if ($installed) { Write-Host 'Open a new terminal to pick up PATH changes.' }
