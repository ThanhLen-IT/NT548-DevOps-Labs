<#
.SYNOPSIS
  Gửi một cảnh báo thử thẳng vào Alertmanager để kiểm tra Slack và Email, không cần gây sự cố.
.EXAMPLE
  .\lab3\alerting\scripts\Send-TestAlert.ps1            # gửi trạng thái firing
  .\lab3\alerting\scripts\Send-TestAlert.ps1 -Resolve   # báo đã phục hồi
#>
[CmdletBinding()]
param([switch]$Resolve)

. "$PSScriptRoot\Common.ps1"
Assert-Lab3Cluster

$now = (Get-Date).ToUniversalTime()
$alert = [ordered]@{
    labels = [ordered]@{ alertname = 'Lab3TestNotification'; lab = 'lab3'; severity = 'info' }
    annotations = [ordered]@{
        summary = 'Kiểm tra kênh thông báo'
        description = 'Cảnh báo thử do Send-TestAlert.ps1 gửi, không phải sự cố.'
    }
    startsAt = $now.AddMinutes(-1).ToString('yyyy-MM-ddTHH:mm:ssZ')
}
# endsAt ở quá khứ nghĩa là đã phục hồi; ở tương lai thì Alertmanager giữ cảnh báo đến thời điểm đó
if ($Resolve) { $alert.endsAt = $now.AddSeconds(-1).ToString('yyyy-MM-ddTHH:mm:ssZ') }
else { $alert.endsAt = $now.AddHours(1).ToString('yyyy-MM-ddTHH:mm:ssZ') }

# Alertmanager API nhận một mảng cảnh báo. JSON được mã hóa base64 (chỉ ký tự ASCII, không bị
# PowerShell thêm BOM hay đổi dấu nháy), giải mã trong container Alertmanager rồi POST tới
# localhost:9093 bằng wget có sẵn trong image.
$body = '[' + ($alert | ConvertTo-Json -Depth 4 -Compress) + ']'
$encoded = [Convert]::ToBase64String($Utf8.GetBytes($body))
$pod = & kubectl @Kubectl -n monitoring get pod -l app.kubernetes.io/name=alertmanager -o 'jsonpath={.items[0].metadata.name}'
if ($LASTEXITCODE -ne 0 -or -not $pod) { throw 'Không thấy Pod Alertmanager trong namespace monitoring.' }
# Container có hệ thống file chỉ đọc nên nối thẳng qua pipe, không ghi file tạm
$post = "echo $encoded | base64 -d | " +
    'wget -q -O /dev/null --header=Content-Type:application/json --post-file=/dev/stdin http://localhost:9093/api/v2/alerts'
Invoke-Native kubectl ($Kubectl + @('-n', 'monitoring', 'exec', $pod, '-c', 'alertmanager', '--', 'sh', '-c', $post))

if ($Resolve) { Write-Host 'Đã gửi trạng thái resolved. Slack và Email nhận tin [RESOLVED] sau khoảng 1 phút.' -ForegroundColor Green }
else { Write-Host 'Đã gửi trạng thái firing. Slack và Email nhận tin [FIRING] sau khoảng 10 giây.' -ForegroundColor Green }
Write-Host 'Kiểm tra số tin đã gửi: .\lab3\alerting\scripts\Get-AlertStatus.ps1'
