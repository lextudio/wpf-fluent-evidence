# Drags one finger upward over each list in the panning window and records whether the list scrolled. Windows only.
param([string]$Api = 'http://localhost:9223/api/v1')
. (Join-Path $PSScriptRoot touch-type.ps1)
function Act($n) { (Invoke-RestMethod "$Api/invoke/actions/$n" -Method Post -Body '{"args":[]}' -ContentType 'application/json' -TimeoutSec 30).returnValue | ConvertFrom-Json }
$lists = Act 'evidence.pan-open'; Start-Sleep 1
$drags = foreach ($l in $lists) { [Touch]::Drag($l.x, $l.top, $l.bottom); Start-Sleep 1 }
[ordered]@{ pointer = (Act 'evidence.pointer').pointer; lists = $lists; drags = $drags; after = Act 'evidence.pan-state' }
