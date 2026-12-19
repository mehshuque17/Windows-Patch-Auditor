# This block runs in the target's Windows PowerShell session.
$CollectInventory = {
    $ErrorActionPreference = 'Stop'
    $os = Get-CimInstance Win32_OperatingSystem
    $version = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $updates = @(Get-HotFix | ForEach-Object {
        $date = ''
        try { if ($_.InstalledOn) { $date = ([datetime]$_.InstalledOn).ToString('yyyy-MM-dd') } } catch { $date = '' }
        [pscustomobject]@{KB=$_.HotFixID; Date=$date}
    })
    $reboot = 'Unknown'
    try {
        $cbs = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending'
        $wu = Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired'
        $sm = Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager'
        $reboot = if ($cbs -or $wu -or $sm.PendingFileRenameOperations) { 'Pending' } else { 'Clear' }
    } catch { $reboot = 'Unknown' }
    [pscustomobject]@{
        OS=$os.Caption; Version=$os.Version; Build=("$($os.BuildNumber).$($version.UBR)").TrimEnd('.')
        Boot=$os.LastBootUpTime.ToString('yyyy-MM-dd HH:mm:ss')
        Days=[math]::Round(((Get-Date) - $os.LastBootUpTime).TotalDays,1)
        Reboot=$reboot; Updates=$updates
    }
}
function New-AuditRow {
    param([string]$Target,$Inventory,[string[]]$Required,[string]$Failure)
    $updates = @($Inventory.Updates | Where-Object { $_.KB })
    $latest = $updates | Where-Object { $_.Date } | Sort-Object Date -Descending | Select-Object -First 1
    $absent = @($Required | Where-Object { $_ -and $_ -notin $updates.KB })
    $check = if ($Failure) { 'Error' } elseif (!$Required) { 'Inventory' } elseif (!$updates.Count) { 'Unknown' } elseif ($absent.Count) { 'Not observed' } else { 'Found' }
    [pscustomobject][ordered]@{
        Target=$Target; OS=$Inventory.OS; Version=$Inventory.Version; Build=$Inventory.Build
        Boot=$Inventory.Boot; Days=$Inventory.Days
        LatestKB=(@($updates | Where-Object { $_.Date -and $_.Date -eq $latest.Date } | ForEach-Object { $_.KB }) -join ', ')
        Date=$latest.Date; Reboot=$(if ($Failure) { 'Unknown' } else { $Inventory.Reboot })
        Check=$check; Required=($Required -join ', ')
        Unobserved=$(if ($check -eq 'Not observed') { $absent -join ', ' } else { '' })
        Hotfixes=(@($updates | ForEach-Object { "$($_.KB) $($_.Date)" }) -join ' | ')
        Error=$Failure
    }
}
