#requires -Version 5.1
[CmdletBinding(DefaultParameterSetName='Live')]
param(
    [Parameter(ParameterSetName='Live')][string[]]$ComputerName = @('localhost'),
    [Parameter(ParameterSetName='List',Mandatory)][string]$ServerList,
    [Parameter(ParameterSetName='Demo',Mandatory)][switch]$Demo,
    [Parameter(ParameterSetName='List')][Parameter(ParameterSetName='Live')][switch]$UseSSL,
    [Parameter(ParameterSetName='List')][Parameter(ParameterSetName='Live')][pscredential]$Credential,
    [Parameter(ParameterSetName='List')][Parameter(ParameterSetName='Live')][string[]]$RequiredKB,
    [string]$OutputDirectory = (Join-Path $HOME 'Windows-Patch-Auditor-Reports'),
    [switch]$OpenReport
)
$ErrorActionPreference = 'Stop'
. "$PSScriptRoot/AuditFunctions.ps1"
if ($Demo) {
    $rows = @(Get-Content "$PSScriptRoot/demo.json" -Raw | ConvertFrom-Json | ForEach-Object { $_ })
} else {
    if ($ServerList) { $ComputerName = Get-Content -LiteralPath $ServerList }
    $targets = @($ComputerName | ForEach-Object { $_.Trim() } | Where-Object { $_ -and !$_.StartsWith('#') } | Select-Object -Unique)
    if (!$targets.Count) { throw 'No targets supplied.' }
    foreach ($target in $targets) {
        if ($target -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*$' -or $target.Length -gt 253) { throw "Invalid host or IPv4 address: $target" }
    }
    foreach ($kb in $RequiredKB) {
        if ($kb -notmatch '^KB[0-9]{5,9}$') { throw "Expected a KB number such as KB1234567. Received $kb" }
    }
    $rows = @(foreach ($target in $targets) {
        Write-Verbose "Reading $target"
        try {
            if ($target -in @('localhost','127.0.0.1',$env:COMPUTERNAME)) {
                $data = & $CollectInventory
            } else {
                $options = @{ ComputerName=$target; ScriptBlock=$CollectInventory; ErrorAction='Stop' }
                if ($Credential) { $options.Credential = $Credential }
                if ($UseSSL -or $target -match '^[0-9.]+$') { $options.UseSSL = $true }
                else { $options.Authentication = 'Kerberos' }
                $data = Invoke-Command @options
            }
            if (!$data.OS) { throw 'No inventory returned' }
            New-AuditRow $target $data $RequiredKB
        } catch {
            New-AuditRow -Target $target -Failure $_.Exception.Message
        }
    })
}
$folder = Join-Path $OutputDirectory (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
[void][IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($folder))
$report = Join-Path $folder 'Report.html'
$rows | ForEach-Object {
    $copy = $_.PSObject.Copy()
    foreach ($field in $copy.PSObject.Properties) {
        if ($field.Value -is [string] -and $field.Value -match '^\s*[=+@-]') { $field.Value = "'" + $field.Value }
    }
    $copy
} | Export-Csv -LiteralPath (Join-Path $folder 'Inventory.csv') -NoTypeInformation -Encoding UTF8
$payload = @{demo=[bool]$Demo; time=(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'); rows=$rows} | ConvertTo-Json -Depth 6 -Compress
$template = Get-Content "$PSScriptRoot/dashboard.html" -Raw -Encoding UTF8
$template.Replace('__DATA__',$payload.Replace('<','\u003c')) | Set-Content -LiteralPath $report -Encoding UTF8
$rows | Format-Table Target,Build,LatestKB,Check,Reboot -AutoSize
Write-Host "Reports saved in $folder"
if ($OpenReport) { Invoke-Item -LiteralPath $report }
