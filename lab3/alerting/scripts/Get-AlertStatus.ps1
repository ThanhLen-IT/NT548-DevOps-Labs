<#
.SYNOPSIS
  Xem trạng thái ba rule Lab3 trong Prometheus, cảnh báo Alertmanager đang giữ và số tin đã gửi qua Slack, Email.
.EXAMPLE
  .\lab3\alerting\scripts\Get-AlertStatus.ps1
  .\lab3\alerting\scripts\Get-AlertStatus.ps1 -Watch      # cập nhật mỗi 15 giây, Ctrl+C để thoát
#>
[CmdletBinding()]
param([switch]$Watch)

. "$PSScriptRoot\Common.ps1"
Assert-Lab3Cluster

function Show-Status {
    Write-Host ("== {0:HH:mm:ss} Prometheus: trạng thái rule ==" -f (Get-Date)) -ForegroundColor Cyan
    $rules = @(Get-Lab3RuleState)
    if ($rules.Count) { $rules | Format-Table -AutoSize | Out-Host }
    else { Write-Host 'Prometheus chưa nạp rule Lab3.' -ForegroundColor Yellow }

    Write-Host '== Alertmanager: cảnh báo lab=lab3 đang hoạt động ==' -ForegroundColor Cyan
    $filter = [uri]::EscapeDataString('lab="lab3"')
    $alerts = @(Get-Lab3Json "$AlertmanagerApi/api/v2/alerts?filter=$filter")
    $alerts = @($alerts | Where-Object { $_ })
    if ($alerts.Count) {
        $alerts | ForEach-Object {
            $target = @($_.labels.deployment, $_.labels.service, $_.labels.instance) | Where-Object { $_ } | Select-Object -First 1
            [pscustomobject]@{ Alert = $_.labels.alertname; Target = $target; Severity = $_.labels.severity; State = $_.status.state }
        } | Format-Table -AutoSize | Out-Host
    }
    else { Write-Host '(không có)' }

    # Đếm theo metric của Alertmanager: mỗi lần gọi Slack hoặc SMTP là một request,
    # request lỗi được thử lại nên số lỗi có thể lớn hơn số tin
    Write-Host '== Alertmanager: số lần gọi Slack, SMTP từ khi Pod khởi động ==' -ForegroundColor Cyan
    $metrics = & kubectl @Kubectl get --raw "$AlertmanagerApi/metrics"
    if ($LASTEXITCODE -ne 0) { throw 'Không đọc được metrics của Alertmanager.' }
    foreach ($channel in 'slack', 'email') {
        $requests = 0
        $failed = 0
        foreach ($line in $metrics) {
            if ($line -match "^alertmanager_notification_requests_total\{[^}]*integration=`"$channel`"[^}]*\}\s+(\S+)$") {
                $requests += [double]$Matches[1]
            }
            elseif ($line -match "^alertmanager_notification_requests_failed_total\{[^}]*integration=`"$channel`"[^}]*\}\s+(\S+)$") {
                $failed += [double]$Matches[1]
            }
        }
        '{0,-6} thành công {1}, lỗi {2}' -f $channel, ($requests - $failed), $failed | Out-Host
    }
}

do {
    Show-Status
    if ($Watch) { Start-Sleep -Seconds 15; Write-Host '' }
} while ($Watch)
