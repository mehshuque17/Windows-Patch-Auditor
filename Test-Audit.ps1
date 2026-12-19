$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
. "$root/AuditFunctions.ps1"
$data = [pscustomobject]@{OS='Test';Updates=@(
    [pscustomobject]@{KB='KB1234567';Date='2026-01-01'}
    [pscustomobject]@{KB='KB1234568';Date='2026-02-01'}
)}
$row = New-AuditRow -Target 'test' -Inventory $data -Required KB1234567,KB1234569
if ($row.Check -ne 'Not observed' -or $row.Unobserved -ne 'KB1234569' -or $row.LatestKB -ne 'KB1234568') { throw 'KB comparison failed' }
if ((New-AuditRow test $data KB1234567).Check -ne 'Found') { throw 'Match failed' }
if ((New-AuditRow test $data).Check -ne 'Inventory') { throw 'Inventory failed' }
if ((New-AuditRow test -Failure 'Offline').Check -ne 'Error') { throw 'Error row failed' }
$data.Updates = @()
if ((New-AuditRow test $data KB1234567).Check -ne 'Unknown') { throw 'Empty result failed' }
$out = Join-Path $env:TEMP ([guid]::NewGuid().ToString())
& "$root/Windows-Patch-Auditor.ps1" -Demo -OutputDirectory $out
$file = Get-ChildItem $out -Filter Inventory.csv -Recurse | Select-Object -First 1
if (@(Import-Csv $file.FullName).Count -ne 8) { throw 'Demo CSV failed' }
if ((Get-Content (Join-Path $file.DirectoryName 'Report.html') -Raw) -match '__DATA__') { throw 'HTML template failed' }
Write-Host 'Tests passed'
