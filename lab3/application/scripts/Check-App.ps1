<#
.SYNOPSIS
  Kiem tra Cau 3: Pod/Service/ServiceMonitor, /metrics cua tung dich vu va Target UP tren Prometheus.
.EXAMPLE
  .\lab3\application\scripts\Check-App.ps1
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$labState = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NT548-Lab3'
$kubeconfig = Join-Path $labState 'kubeconfig'
if (-not (Test-Path -LiteralPath $kubeconfig -PathType Leaf)) { throw "Kubeconfig not found at $kubeconfig." }
$kubectl = @('--kubeconfig', $kubeconfig, '--context', 'kind-lab3')

Write-Host '== 1. Pods, Services, ServiceMonitor in demo-app ==' -ForegroundColor Cyan
kubectl @kubectl -n demo-app get pods,svc,servicemonitor

Write-Host "`n== 2. /metrics of each service (first lines with http_request) ==" -ForegroundColor Cyan
foreach ($svc in 'api-gateway', 'product-service', 'order-service') {
    Write-Host "--- $svc" -ForegroundColor Yellow
    # Di qua API server, khong can port-forward: services/<ten>:<ten-port>/proxy/metrics
    kubectl @kubectl get --raw "/api/v1/namespaces/demo-app/services/${svc}:http/proxy/metrics" |
        Select-String 'http_request' | Select-Object -First 6 | ForEach-Object { $_.Line }
}

Write-Host "`n== 3. Prometheus targets of demo-app (value 1 = UP) ==" -ForegroundColor Cyan
$caFile = Join-Path $labState 'root-ca.crt'
$encodedCa = kubectl @kubectl -n cert-manager get secret lab3-root-ca -o 'jsonpath={.data.tls\.crt}'
if (-not $encodedCa) { throw 'Lab 3 root CA is unavailable.' }
[IO.File]::WriteAllBytes($caFile, [Convert]::FromBase64String($encodedCa))
$query = [uri]::EscapeDataString('up{namespace="demo-app"}')
$json = curl.exe --silent --show-error --noproxy '*' --ssl-revoke-best-effort --cacert $caFile `
    --resolve 'prometheus.lab3.local:8443:127.0.0.1' "https://prometheus.lab3.local:8443/api/v1/query?query=$query"
$result = ($json | ConvertFrom-Json).data.result
$result | ForEach-Object {
    [pscustomobject]@{ job = $_.metric.job; pod = $_.metric.pod; instance = $_.metric.instance; up = $_.value[1] }
} | Format-Table -AutoSize
Write-Host ("Targets found: {0}" -f @($result).Count)
