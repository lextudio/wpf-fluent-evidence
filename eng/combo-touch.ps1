# Opens the ComboBox of the evidence app with a finger, then from code, and records the drop-down's layout both times.
# Windows only; run with the app already started (EVIDENCE_POINTER=1) and DevFlow answering on $Api.
param([string]$Api = 'http://localhost:9223/api/v1', [scriptblock]$Shot)
. (Join-Path $PSScriptRoot touch-type.ps1)
# Some actions return JSON, evidence.open returns the plain name it opened.
function Act($n, $a = @()) {
    $r = (Invoke-RestMethod "$Api/invoke/actions/$n" -Method Post -Body (@{ args = @($a) } | ConvertTo-Json -Compress) -ContentType 'application/json' -TimeoutSec 30).returnValue
    if ($r -is [string] -and $r -match '^\s*[\{\[]') { $r | ConvertFrom-Json } else { $r }
}
$target = Act 'evidence.combo-target'; Start-Sleep 1
$tap = [Touch]::Tap($target.x, $target.y); Start-Sleep 1.5
$byTouch = Act 'evidence.combo-measure'
if ($Shot) { & $Shot 'touch' }
# The same drop-down opened from code, which no touch precedes.
Act 'evidence.combo-target' | Out-Null; Start-Sleep 1
Act 'evidence.open' @('combo') | Out-Null; Start-Sleep 1.5
$byCode = Act 'evidence.combo-measure'
if ($Shot) { & $Shot 'code' }
[ordered]@{ pointer = (Act 'evidence.pointer').pointer; tap = $tap; touch = $byTouch; code = $byCode }
