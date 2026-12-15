<#
.SYNOPSIS
  Tao traffic vao api-gateway (request binh thuong + loi HTTP) de co so lieu cho Prometheus/Grafana.
.EXAMPLE
  .\lab3\application\scripts\Generate-Traffic.ps1                        # 120 giay, 20% request loi
  .\lab3\application\scripts\Generate-Traffic.ps1 -ErrorPercent 0        # chi traffic binh thuong
  .\lab3\application\scripts\Generate-Traffic.ps1 -ErrorPercent 70 -DurationSeconds 300   # nhieu loi 5xx
#>
[CmdletBinding()]
param(
    [int]$DurationSeconds = 120,
    [ValidateRange(0, 100)][int]$ErrorPercent = 20,
    [int]$LocalPort = 8081
)

$ErrorActionPreference = 'Stop'

$labState = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NT548-Lab3'
$kubeconfig = Join-Path $labState 'kubeconfig'
if (-not (Test-Path -LiteralPath $kubeconfig -PathType Leaf)) { throw "Kubeconfig not found at $kubeconfig." }
$kubectlExe = (Get-Command kubectl -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source
$curlExe = (Get-Command curl.exe -CommandType Application -ErrorAction Stop | Select-Object -First 1).Source

$base = "http://127.0.0.1:$LocalPort"
$bodyFile = Join-Path $env:TEMP 'lab3-order-body.json'
$badBodyFile = Join-Path $env:TEMP 'lab3-order-bad.json'
Set-Content -LiteralPath $bodyFile -Value '{"product_id": 1, "quantity": 2}' -Encoding ascii
Set-Content -LiteralPath $badBodyFile -Value '{"product_id": 999, "quantity": 1}' -Encoding ascii

# Mo ket noi tam tu may ban den api-gateway trong cluster
$pf = Start-Process -FilePath $kubectlExe -PassThru -WindowStyle Hidden -ArgumentList @(
    '--kubeconfig', "`"$kubeconfig`"", '--context', 'kind-lab3', '-n', 'demo-app',
    'port-forward', 'svc/api-gateway', "${LocalPort}:8080")

function Send-Request {
    param([string]$Method, [string]$Path, [string]$BodyFile)
    $curlArgs = @('--silent', '--output', 'NUL', '--write-out', '%{http_code}', '--max-time', '10', '-X', $Method)
    if ($BodyFile) { $curlArgs += @('-H', 'Content-Type: application/json', '--data-binary', "@$BodyFile") }
    $curlArgs += "$base$Path"
    return (& $curlExe @curlArgs)
}

try {
    $ready = $false
    for ($i = 0; $i -lt 20 -and -not $ready; $i++) {
        Start-Sleep -Seconds 1
        $ready = ((Send-Request 'GET' '/health' $null) -eq '200')
    }
    if (-not $ready) { throw 'Could not reach api-gateway through port-forward.' }

    # Request tot (binh thuong) va request loi (5xx, 404, 400)
    $good = @(
        @('GET', '/api/products', $null), @('GET', '/api/products/1', $null),
        @('GET', '/api/products/2', $null), @('GET', '/api/orders', $null),
        @('POST', '/api/orders', $bodyFile), @('GET', '/api/slow', $null))
    $bad = @(
        @('GET', '/api/error', $null), @('GET', '/api/error', $null),
        @('GET', '/api/products/999', $null), @('POST', '/api/orders', $badBodyFile))

    $stats = @{}
    $end = (Get-Date).AddSeconds($DurationSeconds)
    Write-Host "Sending traffic for $DurationSeconds s (error share: $ErrorPercent%). Press Ctrl+C to stop early."
    while ((Get-Date) -lt $end) {
        $pool = if ((Get-Random -Minimum 0 -Maximum 100) -lt $ErrorPercent) { $bad } else { $good }
        $r = $pool[(Get-Random -Minimum 0 -Maximum $pool.Count)]
        $code = Send-Request $r[0] $r[1] $r[2]
        $stats[$code] = 1 + [int]$stats[$code]
        Start-Sleep -Milliseconds 150
    }
    Write-Host 'Done. Responses by HTTP status:' -ForegroundColor Green
    $stats.GetEnumerator() | Sort-Object Name | ForEach-Object { Write-Host ("  {0} : {1}" -f $_.Name, $_.Value) }
}
finally {
    if ($pf -and -not $pf.HasExited) { Stop-Process -Id $pf.Id -Force }
}
