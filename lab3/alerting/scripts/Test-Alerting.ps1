<#
.SYNOPSIS
  Kiểm tra offline, không cần cluster: cú pháp ba rule, test rule bằng promtool và cấu hình Alertmanager bằng amtool.
.DESCRIPTION
  Dùng promtool và amtool trong PATH nếu có, nếu không thì chạy bằng image Docker
  prom/prometheus:v3.5.0 và prom/alertmanager:v0.28.1.
.EXAMPLE
  .\lab3\alerting\scripts\Test-Alerting.ps1
#>
[CmdletBinding()]
param()

. "$PSScriptRoot\Common.ps1"
$tests = Join-Path $AlertingRoot 'tests'
$build = Join-Path $tests '.build'
New-Item -ItemType Directory -Path $build -Force | Out-Null

# PrometheusRule bọc rule trong spec:, promtool chỉ nhận phần bên trong
$lines = [IO.File]::ReadAllLines((Join-Path $AlertingRoot 'prometheus-rules.yaml'), $Utf8)
$start = [Array]::IndexOf($lines, 'spec:')
if ($start -lt 0) { throw 'prometheus-rules.yaml thiếu dòng spec:' }
$rules = $lines[($start + 1)..($lines.Count - 1)] | ForEach-Object { if ($_.StartsWith('  ')) { $_.Substring(2) } else { $_ } }
[IO.File]::WriteAllLines((Join-Path $build 'rules.yml'), [string[]]$rules, $Utf8)

# Thay giá trị giả để amtool kiểm tra được cấu hình Alertmanager
$config = [IO.File]::ReadAllText((Join-Path $AlertingRoot 'alertmanager.yaml'), $Utf8)
$config = $config.Replace('__SMTP_SMARTHOST__', 'smtp.example.com:587').Replace('__SMTP_REQUIRE_TLS__', 'true')
$config = [regex]::Replace($config, '__[A-Z_]+__', 'lab3@example.com')
[IO.File]::WriteAllText((Join-Path $build 'alertmanager.yml'), $config, $Utf8)

function Invoke-Tool {
    param([string]$Tool, [string]$Image, [string[]]$Arguments)
    if (Get-Command $Tool -CommandType Application -ErrorAction SilentlyContinue) {
        Push-Location $tests
        try { Invoke-Native $Tool $Arguments } finally { Pop-Location }
    }
    else {
        Invoke-Native docker (@('run', '--rm', '-v', "${tests}:/tests", '-w', '/tests', '--entrypoint', $Tool, $Image) + $Arguments)
    }
}

Write-Host '== 1/3 promtool check rules ==' -ForegroundColor Cyan
Invoke-Tool promtool 'prom/prometheus:v3.5.0' @('check', 'rules', '.build/rules.yml')
Write-Host '== 2/3 promtool test rules ==' -ForegroundColor Cyan
Invoke-Tool promtool 'prom/prometheus:v3.5.0' @('test', 'rules', 'rules.test.yaml')
Write-Host '== 3/3 amtool check-config ==' -ForegroundColor Cyan
Invoke-Tool amtool 'prom/alertmanager:v0.28.1' @('check-config', '.build/alertmanager.yml')
Write-Host 'Đạt cả ba bước kiểm tra.' -ForegroundColor Green
