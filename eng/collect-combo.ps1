# Starts one build of the evidence app (pointer input on), opens its ComboBox by touch and from code, and writes the
# layout and screenshots to out/. Windows only. Used by wpf-build.yml on the installed .NET and on a patched WPF build.
param([Parameter(Mandatory)][string]$AppDir, [Parameter(Mandatory)][string]$Label, [string]$Out = 'out')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
$api = 'http://localhost:9223/api/v1'
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path $Out).Path
function Save-Screen([string]$path) {
    $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
    $bitmap = New-Object System.Drawing.Bitmap $b.Width, $b.Height
    $g = [System.Drawing.Graphics]::FromImage($bitmap)
    $g.CopyFromScreen($b.Location, [System.Drawing.Point]::Empty, $b.Size)
    $bitmap.Save($path, [System.Drawing.Imaging.ImageFormat]::Png)
    $g.Dispose(); $bitmap.Dispose()
}
$env:EVIDENCE_POINTER = '1'
# Start-Process can resolve a relative path against -WorkingDirectory: pass the full path.
$exe = Join-Path (Resolve-Path $AppDir).Path 'FluentEvidence.exe'
$p = Start-Process $exe -ArgumentList 'Light', 'stock' -PassThru -WorkingDirectory $Out
try {
    $ready = $false
    for ($i = 0; $i -lt 40 -and -not $ready; $i++) {
        if ($p.HasExited) { throw "the app exited with $($p.ExitCode): $(Get-Content (Join-Path $Out crash.txt) -Raw -ErrorAction SilentlyContinue)" }
        try { Invoke-RestMethod "$api/agent/status" -TimeoutSec 5 | Out-Null; $ready = $true } catch { $last = $_; Start-Sleep -Milliseconds 500 }
    }
    if (-not $ready) { throw "DevFlow did not answer: $last" }
    Start-Sleep 3
    $shot = { param($what) Save-Screen (Join-Path $Out "combo-$Label-$what.png") }
    $result = & (Join-Path $PSScriptRoot combo-touch.ps1) -Shot $shot
    $result | ConvertTo-Json -Depth 12 | Set-Content (Join-Path $Out "combo-$Label.json") -Encoding utf8
    Get-Content (Join-Path $Out "combo-$Label.json") -Raw | Write-Host
}
finally { $env:EVIDENCE_POINTER = $null; if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() } }
