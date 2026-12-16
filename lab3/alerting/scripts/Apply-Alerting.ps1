<#
.SYNOPSIS
  Câu 4: tạo Secret Alertmanager từ .env, áp dụng ba PrometheusRule và cấu hình Alertmanager gửi Slack, Email.
.EXAMPLE
  .\lab3\alerting\scripts\Apply-Alerting.ps1
  .\lab3\alerting\scripts\Apply-Alerting.ps1 -SkipHelm      # chỉ cập nhật Secret và rule, không chạy helm upgrade
.NOTES
  Điều kiện: cluster kind-lab3 và release monitoring của TV1 đã chạy.
  Chạy lại script này sau mỗi lần chạy lại lab3\monitoring\Deploy-Lab3.ps1, vì script đó
  dùng values.yaml gốc và đưa Alertmanager về cấu hình mặc định.
#>
[CmdletBinding()]
param(
    [string]$EnvFile,
    [switch]$SkipHelm
)

. "$PSScriptRoot\Common.ps1"
Assert-Lab3Cluster
if (-not $EnvFile) { $EnvFile = Join-Path $AlertingRoot '.env' }

Write-Host '== 1/5 Đọc .env ==' -ForegroundColor Cyan
if (-not (Test-Path -LiteralPath $EnvFile -PathType Leaf)) {
    throw "Thiếu $EnvFile. Sao chép .env.example thành .env rồi điền giá trị."
}
$settings = @{}
foreach ($line in Get-Content -LiteralPath $EnvFile -Encoding UTF8) {
    if ($line -match '^\s*([A-Z_]+)=(.*)$') { $settings[$Matches[1]] = $Matches[2].Trim() }
}
$required = 'SLACK_WEBHOOK_URL', 'SMTP_SMARTHOST', 'SMTP_FROM', 'SMTP_USERNAME', 'SMTP_PASSWORD', 'SMTP_REQUIRE_TLS', 'EMAIL_TO'
$missing = @($required | Where-Object { -not $settings[$_] })
if ($missing.Count) { throw "Chưa điền trong .env: $($missing -join ', ')" }
if ($settings.SLACK_WEBHOOK_URL -notmatch '^https://hooks\.slack\.com/') { throw 'SLACK_WEBHOOK_URL phải bắt đầu bằng https://hooks.slack.com/' }
if ($settings.SMTP_REQUIRE_TLS -notin 'true', 'false') { throw 'SMTP_REQUIRE_TLS chỉ nhận true hoặc false.' }
foreach ($key in 'SMTP_SMARTHOST', 'SMTP_FROM', 'SMTP_USERNAME', 'EMAIL_TO') {
    if ($settings[$key] -match '["\\]') { throw "$key không được chứa dấu nháy kép hoặc dấu \." }
}

Write-Host '== 2/5 Tạo Secret alertmanager-lab3 ==' -ForegroundColor Cyan
# Thay __KEY__ trong alertmanager.yaml; webhook và mật khẩu nằm ở key riêng của Secret
$config = [IO.File]::ReadAllText((Join-Path $AlertingRoot 'alertmanager.yaml'), $Utf8)
foreach ($key in 'SMTP_SMARTHOST', 'SMTP_FROM', 'SMTP_USERNAME', 'SMTP_REQUIRE_TLS', 'EMAIL_TO') {
    $config = $config.Replace("__${key}__", $settings[$key])
}
$secret = [ordered]@{
    apiVersion = 'v1'
    kind = 'Secret'
    metadata = @{ name = 'alertmanager-lab3'; namespace = 'monitoring'; labels = @{ 'app.kubernetes.io/part-of' = 'lab3-alerting' } }
    type = 'Opaque'
    stringData = [ordered]@{
        'alertmanager.yaml' = $config
        slack_webhook_url = $settings.SLACK_WEBHOOK_URL
        smtp_password = $settings.SMTP_PASSWORD
    }
}
Invoke-KubectlStdin ($secret | ConvertTo-Json -Depth 5 -Compress) @('apply', '-f', '-')

Write-Host '== 3/5 Áp dụng PrometheusRule ==' -ForegroundColor Cyan
Invoke-Native kubectl ($Kubectl + @('apply', '-f', (Join-Path $AlertingRoot 'prometheus-rules.yaml')))

if (-not $SkipHelm) {
    Write-Host '== 4/5 Cấu hình Alertmanager dùng Secret (helm upgrade release monitoring) ==' -ForegroundColor Cyan
    Get-Command helm -CommandType Application -ErrorAction Stop | Out-Null
    Invoke-Native helm ($Helm + @('upgrade', 'monitoring', 'kube-prometheus-stack',
        '--repo', 'https://prometheus-community.github.io/helm-charts', '--version', '93.5.0',
        '--namespace', 'monitoring',
        '--values', (Join-Path $Lab3Root 'monitoring\values.yaml'),
        '--values', (Join-Path $AlertingRoot 'alertmanager-values.yaml'),
        '--wait', '--timeout', '10m'))
}
else {
    Write-Host '== 4/5 Bỏ qua helm upgrade (-SkipHelm) ==' -ForegroundColor Cyan
}

Write-Host '== 5/5 Chờ Prometheus nạp rule và Alertmanager nạp cấu hình (tối đa 4 phút) ==' -ForegroundColor Cyan
Invoke-Native kubectl ($Kubectl + @('-n', 'monitoring', 'wait', 'pod', '-l', 'app.kubernetes.io/name=alertmanager',
    '--for=condition=Ready', '--timeout=3m'))
$deadline = (Get-Date).AddMinutes(4)
$rulesLoaded = $false
$configLoaded = $false
while ((Get-Date) -lt $deadline -and -not ($rulesLoaded -and $configLoaded)) {
    if (-not $rulesLoaded) { $rulesLoaded = (@(Get-Lab3RuleState).Count -eq $Lab3Rules.Count) }
    if (-not $configLoaded) {
        $status = Get-Lab3Json "$AlertmanagerApi/api/v2/status"
        $configLoaded = $status.config.original -match 'slack-and-email'
    }
    if (-not ($rulesLoaded -and $configLoaded)) { Start-Sleep -Seconds 10 }
}
if (-not $rulesLoaded) { throw 'Prometheus chưa nạp đủ ba rule Lab3. Kiểm tra nhãn release và ruleSelector (README mục 7).' }
if (-not $configLoaded) { throw 'Alertmanager chưa nạp cấu hình Slack/Email. Xem log Prometheus Operator (README mục 7).' }

Get-Lab3RuleState | Format-Table -AutoSize
Write-Host 'Xong. Thử kênh thông báo: .\lab3\alerting\scripts\Send-TestAlert.ps1' -ForegroundColor Green
