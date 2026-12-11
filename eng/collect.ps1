# Runs the app in every theme and source, and writes screenshots and measured values to out/. Windows only.
param([string]$Exe = "app/bin/Release/net10.0-windows/FluentEvidence.exe", [string]$Out = "out")
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class HighContrast
{
    [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
    struct HIGHCONTRAST { public int cbSize; public int dwFlags; public IntPtr lpszDefaultScheme; }
    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    static extern bool SystemParametersInfoW(int action, int param, ref HIGHCONTRAST value, int flags);
    public static bool IsOn { get { var h = new HIGHCONTRAST { cbSize = Marshal.SizeOf<HIGHCONTRAST>() }; SystemParametersInfoW(0x42, h.cbSize, ref h, 0); return (h.dwFlags & 1) != 0; } }
    public static bool Set(bool on, string scheme)
    {
        var h = new HIGHCONTRAST { cbSize = Marshal.SizeOf<HIGHCONTRAST>(), dwFlags = on ? 0x3 : 0x2, lpszDefaultScheme = Marshal.StringToHGlobalUni(scheme) };
        return SystemParametersInfoW(0x43, h.cbSize, ref h, 3);
    }
}
'@
$Exe = (Resolve-Path $Exe).Path
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
$api = 'http://localhost:9223/api/v1'

function Invoke-Evidence([string]$name, [object[]]$arguments = @()) {
    $body = @{ args = @($arguments) } | ConvertTo-Json -Compress
    $r = Invoke-RestMethod "$api/invoke/actions/$name" -Method Post -Body $body -ContentType 'application/json' -TimeoutSec 30
    $r.returnValue
}

function Save-Screen([string]$path) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bitmap.Dispose()
}

function Collect([string]$theme, [string]$source, [string]$label) {
    Write-Host "== $label $source"
    $p = Start-Process $Exe -ArgumentList $theme, $source -PassThru -WorkingDirectory $Out
    try {
        $ready = $false
        for ($i = 0; $i -lt 30 -and -not $ready; $i++) {
            if ($p.HasExited) { throw "the app exited with $($p.ExitCode): $(Get-Content (Join-Path $Out crash.txt) -Raw -ErrorAction SilentlyContinue)" }
            try { Invoke-RestMethod "$api/agent/status" -TimeoutSec 5 | Out-Null; $ready = $true } catch { $last = $_; Start-Sleep -Milliseconds 500 }
        }
        if (-not $ready) { Save-Screen (Join-Path $Out "$label-$source-no-answer.png"); throw "DevFlow did not answer: $last" }
        Start-Sleep 2
        $prefix = Join-Path $Out "$label-$source"
        Save-Screen "$prefix.png"
        $result = [ordered]@{ data = Invoke-Evidence 'evidence.data' | ConvertFrom-Json }
        $result.focus = Invoke-Evidence 'evidence.focus-cell' | ConvertFrom-Json
        Start-Sleep 1
        Save-Screen "$prefix-focus.png"
        $result.selected = Invoke-Evidence 'evidence.select-cell' | ConvertFrom-Json
        Start-Sleep 1
        Save-Screen "$prefix-selected.png"
        $result.disabledAppStyle = Invoke-Evidence 'evidence.disabled-app-style' | ConvertFrom-Json
        $result.cellsPresenter = Invoke-Evidence 'evidence.cells-presenter-style' | ConvertFrom-Json
        $result.popups = [ordered]@{}
        foreach ($popup in 'combo', 'context', 'tooltip', 'menu', 'overflow', 'combo-flipped') {
            if ($popup -eq 'combo-flipped') { Invoke-Evidence 'evidence.open' @('none') | Out-Null; Invoke-Evidence 'evidence.move' @(400) | Out-Null; Start-Sleep 1 }
            Invoke-Evidence 'evidence.open' @($popup) | Out-Null
            Start-Sleep 1
            Save-Screen "$prefix-$popup.png"
            $result.popups[$popup] = Invoke-Evidence 'evidence.popup' @($popup) | ConvertFrom-Json
        }
        if ($theme -eq 'Light') { try { $result.touch = & (Join-Path $PSScriptRoot touch.ps1) } catch { $result.touch = "failed: $_" }; Save-Screen "$prefix-touch.png" }
        $result | ConvertTo-Json -Depth 12 | Set-Content "$prefix.json" -Encoding utf8
        Get-Content "$prefix.json" -Raw | Write-Host
    }
    catch { Write-Host "FAILED $label $source : $_"; $script:failed++ }
    finally { if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() } }
}

# The same drags with WPF's WM_POINTER stack (EVIDENCE_POINTER=1): the default stack needs a touch digitizer.
function Collect-PointerTouch([string]$source) {
    Write-Host "== Light $source pointer touch"
    $env:EVIDENCE_POINTER = '1'
    $p = Start-Process $Exe -ArgumentList 'Light', $source -PassThru -WorkingDirectory $Out
    try {
        $ready = $false
        for ($i = 0; $i -lt 30 -and -not $ready; $i++) {
            if ($p.HasExited) { throw "the app exited with $($p.ExitCode)" }
            try { Invoke-RestMethod "$api/agent/status" -TimeoutSec 5 | Out-Null; $ready = $true } catch { $last = $_; Start-Sleep -Milliseconds 500 }
        }
        if (-not $ready) { throw "DevFlow did not answer: $last" }
        Start-Sleep 2
        $prefix = Join-Path $Out "Light-$source-pointer-touch"
        $touch = & (Join-Path $PSScriptRoot touch.ps1)
        Save-Screen "$prefix.png"
        $touch | ConvertTo-Json -Depth 12 | Set-Content "$prefix.json" -Encoding utf8
        Get-Content "$prefix.json" -Raw | Write-Host
    }
    catch { Write-Host "FAILED Light $source pointer touch : $_"; $script:failed++ }
    finally { $env:EVIDENCE_POINTER = $null; if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() } }
}

$failed = 0
# The first start on a fresh machine is slow: do it once without measuring.
$warm = Start-Process $Exe -PassThru -WorkingDirectory $Out; Start-Sleep 20; if (-not $warm.HasExited) { $warm.Kill(); $warm.WaitForExit() }

foreach ($theme in 'Light', 'Dark') { foreach ($source in 'stock', 'main', 'fixed') { Collect $theme $source $theme } }
foreach ($source in 'stock', 'main', 'fixed') { Collect-PointerTouch $source }

# "High Contrast White" is the light contrast theme (Desert in the Windows 11 settings).
Write-Host "contrast theme on: $([HighContrast]::Set($true, 'High Contrast White'))"
Start-Sleep 8
if (-not [HighContrast]::IsOn) { Start-Process 'C:\Windows\Resources\Ease of Access Themes\hcwhite.theme'; Start-Sleep 10 }
Write-Host "contrast theme is on: $([HighContrast]::IsOn)"
foreach ($source in 'stock', 'main', 'fixed') { Collect 'System' $source 'Contrast' }
Write-Host "contrast theme on: $([HighContrast]::Set($true, 'High Contrast Black'))"
Start-Sleep 8
foreach ($source in 'stock', 'main', 'fixed') { Collect 'System' $source 'ContrastBlack' }
[HighContrast]::Set($false, '') | Out-Null
if ($failed) { throw "$failed run(s) failed" }
