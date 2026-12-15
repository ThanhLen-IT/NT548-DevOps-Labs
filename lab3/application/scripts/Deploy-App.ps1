<#
.SYNOPSIS
  Build image, nap vao cluster kind "lab3" va trien khai 3 microservices + ServiceMonitor.
.NOTES
  Chay tu goc repo:  .\lab3\application\scripts\Deploy-App.ps1
  Dieu kien: cluster kind-lab3 va monitoring stack (TV1) da chay.
#>
[CmdletBinding()]
param(
    [string]$Image = 'nt548-lab3/app:1.0.0'
)

$ErrorActionPreference = 'Stop'

function Invoke-Native {
    param([string]$File, [string[]]$Arguments)
    & $File @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$File failed with exit code $LASTEXITCODE." }
}

foreach ($command in 'docker', 'kind', 'kubectl') {
    Get-Command $command -CommandType Application -ErrorAction Stop | Out-Null
}

$appRoot = Split-Path $PSScriptRoot -Parent
$labState = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NT548-Lab3'
$kubeconfig = Join-Path $labState 'kubeconfig'
if (-not (Test-Path -LiteralPath $kubeconfig -PathType Leaf)) {
    throw "Kubeconfig not found at $kubeconfig. Deploy the monitoring stack first (lab3\monitoring\Deploy-Lab3.ps1)."
}
$kubectl = @('--kubeconfig', $kubeconfig, '--context', 'kind-lab3')

Write-Host '== 1/4 Build image ==' -ForegroundColor Cyan
Invoke-Native docker @('build', '-t', $Image, $appRoot)

Write-Host '== 2/4 Load image into kind cluster lab3 ==' -ForegroundColor Cyan
Invoke-Native kind @('load', 'docker-image', $Image, '--name', 'lab3')

Write-Host '== 3/4 Apply manifests ==' -ForegroundColor Cyan
Invoke-Native kubectl ($kubectl + @('apply', '-f', (Join-Path $appRoot 'k8s\namespace.yaml')))
Invoke-Native kubectl ($kubectl + @('apply', '-f', (Join-Path $appRoot 'k8s')))

Write-Host '== 4/4 Wait for deployments ==' -ForegroundColor Cyan
foreach ($d in 'product-service', 'order-service', 'api-gateway') {
    Invoke-Native kubectl ($kubectl + @('-n', 'demo-app', 'rollout', 'status', "deployment/$d", '--timeout=3m'))
}
Invoke-Native kubectl ($kubectl + @('-n', 'demo-app', 'get', 'pods,svc,servicemonitor'))
