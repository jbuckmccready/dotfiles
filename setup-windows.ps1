#Requires -Version 5.1
<#
.SYNOPSIS
Link native Windows configs to this checkout. Run as the developer account.
.EXAMPLE
.\setup-windows.ps1 -Install -WhatIf
.EXAMPLE
.\setup-windows.ps1 -Package psmux -Install
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [ValidateSet('nvim', 'psmux')]
    [string[]] $Package = @('nvim', 'psmux'),

    # Also install missing applications. Never upgrade existing tools.
    [switch] $Install
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Run this script on Windows.' }

# WinGet defaults to MSIX. Its WindowsApps alias can fail in OpenSSH sessions.
function Test-StandalonePowerShell([string] $Directory) {
    if (!$Directory -or $Directory -match '(^|[\\/])WindowsApps([\\/]|$)') { return $false }
    $exe = Get-Item -LiteralPath (Join-Path $Directory 'pwsh.exe') -ErrorAction SilentlyContinue
    return ($null -ne $exe -and $exe.VersionInfo.ProductMajorPart -eq 7)
}

function Install-StandalonePowerShell([string] $Destination) {
    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
    $release = Invoke-RestMethod 'https://api.github.com/repos/PowerShell/PowerShell/releases/latest'
    if ($release.tag_name -notmatch '^v7\.\d+\.\d+$') { throw "Expected a stable PowerShell 7 release, got $($release.tag_name)." }
    $name = "PowerShell-$($release.tag_name.Substring(1))-win-$arch.zip"
    $asset = $release.assets | Where-Object name -eq $name
    if (!$asset -or $asset.digest -notmatch '^sha256:[0-9a-f]{64}$') { throw "No verified release asset for $name." }

    # Stage alongside the destination so a failed install cannot leave a partial shell.
    $parent = [IO.Path]::GetFullPath((Join-Path $env:LOCALAPPDATA 'Programs\PowerShell'))
    if ($Destination -ne (Join-Path $parent '7')) { throw "Unexpected install location $Destination." }
    $stage = Join-Path $parent ([guid]::NewGuid().ToString('N'))
    $zip = [IO.Path]::GetTempFileName()
    try {
        Write-Host "Downloading $name"
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/PowerShell/PowerShell/releases/download/$($release.tag_name)/$name" -OutFile $zip
        if ("sha256:$((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash)" -ne $asset.digest) {
            throw "SHA256 mismatch for $name."
        }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        [IO.Compression.ZipFile]::ExtractToDirectory($zip, $stage)
        $exe = Join-Path $stage 'pwsh.exe'
        $signature = Get-AuthenticodeSignature -FilePath $exe
        if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'CN=Microsoft Corporation,') {
            throw "Invalid Microsoft signature on $exe."
        }
        $version = & $exe -NoLogo -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.ToString()'
        if ($LASTEXITCODE -ne 0 -or "v$version" -ne $release.tag_name) { throw "Failed to verify PowerShell $version." }
        [IO.Directory]::Move($stage, $Destination)
    } finally {
        Remove-Item -LiteralPath $zip -Force
        if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
    }
}

function Initialize-PsmuxShell {
    # Ignore process-only PATH entries injected by an editor or another bundled shell.
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $key = Get-Item -LiteralPath 'HKCU:\Environment'
    $raw = $key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
    $paths = @("$machine;$raw" -split ';' | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_.Trim('"')) } |
        Where-Object { $_ -and [IO.File]::Exists([IO.Path]::Combine($_, 'pwsh.exe')) })
    if ($paths.Count -and (Test-StandalonePowerShell $paths[0])) { return }

    $dir = $paths | Where-Object { Test-StandalonePowerShell $_ } | Select-Object -First 1
    if (!$dir) { $dir = Join-Path $env:LOCALAPPDATA 'Programs\PowerShell\7' }
    $missing = !(Test-StandalonePowerShell $dir)
    if (!$Install) {
        Write-Warning 'psmux needs standalone PowerShell 7 first on PATH for SSH. Run with -Install to set it up.'
        return
    }
    if ($paths.Count -and $paths[0] -in ($machine -split ';')) {
        throw "A machine PATH entry takes precedence over user PATH. Check $($paths[0])\pwsh.exe first."
    }
    if ($missing -and (Test-Path -LiteralPath $dir)) { throw "Refusing to overwrite $dir. Check this installation first." }
    if (!$PSCmdlet.ShouldProcess($dir, 'Ensure standalone PowerShell 7 and prioritize it on user PATH')) { return }
    if ($missing) { Install-StandalonePowerShell $dir }

    # Preserve expandable entries such as %USERPROFILE% and avoid duplicates on reruns.
    $rest = $raw -split ';' | Where-Object {
        $_ -and [Environment]::ExpandEnvironmentVariables($_.Trim('"')).TrimEnd('\') -ne $dir.TrimEnd('\')
    }
    $newPath = (@($dir) + @($rest)) -join ';'
    if ($newPath -ne $raw) {
        $kind = if ($raw) { $key.GetValueKind('Path') } else { 'ExpandString' }
        if ($key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames) -cne $raw) {
            throw 'User PATH changed during installation. Rerun setup to finish.'
        }
        New-ItemProperty -LiteralPath 'HKCU:\Environment' -Name Path -Value $newPath -PropertyType $kind -Force | Out-Null
        if (!('Dotfiles.EnvironmentNotice' -as [type])) {
            Add-Type -Namespace Dotfiles -Name EnvironmentNotice -MemberDefinition '[DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr hwnd, uint msg, IntPtr w, string l, uint flags, uint ms, out IntPtr result);'
        }
        $result = [IntPtr]::Zero
        [void][Dotfiles.EnvironmentNotice]::SendMessageTimeout([IntPtr]0xffff, 0x1a, [IntPtr]::Zero, 'Environment', 2, 1500, [ref]$result)
    }
    Write-Host "Standalone PowerShell 7 at $dir. Open a fresh terminal or SSH connection."
}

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

if ('psmux' -in $Package) { Initialize-PsmuxShell }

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
