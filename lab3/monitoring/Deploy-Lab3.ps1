[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Invoke-Lab3Command {
    param([string]$File, [string[]]$Arguments)

    & $File @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$File failed with exit code $LASTEXITCODE."
    }
}

foreach ($command in 'docker', 'kind', 'kubectl', 'helm') {
    Get-Command $command -CommandType Application -ErrorAction Stop | Out-Null
}

$dockerEndpoint = $env:DOCKER_HOST
if ($env:DOCKER_CONTEXT -or -not $dockerEndpoint) {
    $dockerEndpoint = Invoke-Lab3Command docker @('context', 'inspect', '--format', '{{.Endpoints.docker.Host}}')
}
if ($dockerEndpoint -notmatch '^(npipe|unix)://') {
    throw 'Select a local Docker context before deploying Lab 3.'
}
if ((Invoke-Lab3Command docker @('info', '--format', '{{.OSType}}')) -ne 'linux') {
    throw 'Lab 3 requires Docker in Linux containers mode.'
}

$labState = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NT548-Lab3'
New-Item -ItemType Directory -Path $labState -Force | Out-Null
$kubeconfig = Join-Path $labState 'kubeconfig'
$context = 'kind-lab3'
$kubectl = @('--kubeconfig', $kubeconfig, '--context', $context)
$helm = @('--kubeconfig', $kubeconfig, '--kube-context', $context)

$clusters = Invoke-Lab3Command kind @('get', 'clusters')
if ('lab3' -notin $clusters) {
    Invoke-Lab3Command kind @('create', 'cluster', '--config', (Join-Path $PSScriptRoot 'cluster/kind.yaml'),
        '--kubeconfig', $kubeconfig)
} elseif (-not (Test-Path -LiteralPath $kubeconfig -PathType Leaf)) {
    throw "A kind cluster named lab3 already exists without the expected kubeconfig at $kubeconfig."
}

Invoke-Lab3Command kubectl ($kubectl + @('cluster-info'))
Invoke-Lab3Command helm ($helm + @('upgrade', '--install', 'cilium', 'cilium', '--repo', 'https://helm.cilium.io',
    '--version', '1.20.5', '--namespace', 'kube-system',
    '--values', (Join-Path $PSScriptRoot 'cluster/cilium-values.yaml'), '--wait', '--timeout', '12m'))
Invoke-Lab3Command kubectl ($kubectl + @('wait', 'node/lab3-control-plane', '--for=condition=Ready', '--timeout=5m'))

Invoke-Lab3Command kubectl ($kubectl + @('apply', '-f', (Join-Path $PSScriptRoot 'namespace.yaml')))
$adminSecret = Invoke-Lab3Command kubectl ($kubectl + @('-n', 'monitoring', 'get', 'secret/lab3-grafana-admin',
    '--ignore-not-found', '-o', 'name'))
if (-not $adminSecret) {
    $secret = @{
        apiVersion = 'v1'
        kind = 'Secret'
        metadata = @{ name = 'lab3-grafana-admin'; namespace = 'monitoring' }
        type = 'Opaque'
        stringData = @{ 'admin-user' = 'admin'; 'admin-password' = [guid]::NewGuid().ToString('N') }
    }
    $secret | ConvertTo-Json -Depth 4 -Compress | & kubectl @kubectl create -f -
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not create the Grafana admin Secret.'
    }
}

Invoke-Lab3Command helm ($helm + @('upgrade', '--install', 'monitoring', 'kube-prometheus-stack',
    '--repo', 'https://prometheus-community.github.io/helm-charts', '--version', '93.5.0',
    '--namespace', 'monitoring', '--values', (Join-Path $PSScriptRoot 'values.yaml'),
    '--wait', '--timeout', '15m'))
foreach ($pod in 'prometheus-lab3-monitoring-prometheus-0', 'alertmanager-lab3-monitoring-alertmanager-0') {
    Invoke-Lab3Command kubectl ($kubectl + @('-n', 'monitoring', 'wait', "pod/$pod", '--for=create', '--timeout=5m'))
    Invoke-Lab3Command kubectl ($kubectl + @('-n', 'monitoring', 'wait', "pod/$pod", '--for=condition=Ready', '--timeout=5m'))
}

Invoke-Lab3Command helm ($helm + @('upgrade', '--install', 'cert-manager', 'cert-manager', '--repo', 'https://charts.jetstack.io',
    '--version', 'v1.20.5', '--namespace', 'cert-manager', '--create-namespace', '--set', 'crds.enabled=true',
    '--wait', '--timeout', '8m'))
Invoke-Lab3Command kubectl ($kubectl + @('apply', '-f', (Join-Path $PSScriptRoot 'cert-manager/bootstrap.yaml')))
Invoke-Lab3Command kubectl ($kubectl + @('-n', 'cert-manager', 'wait', 'certificate/lab3-root-ca',
    '--for=condition=Ready', '--timeout=3m'))
Invoke-Lab3Command kubectl ($kubectl + @('apply', '-f', (Join-Path $PSScriptRoot 'cert-manager/ca-issuer.yaml')))
Invoke-Lab3Command kubectl ($kubectl + @('wait', 'clusterissuer/lab3-ca', '--for=condition=Ready', '--timeout=3m'))
Invoke-Lab3Command kubectl ($kubectl + @('apply', '-f', (Join-Path $PSScriptRoot 'cert-manager/certificates.yaml')))
Invoke-Lab3Command kubectl ($kubectl + @('-n', 'monitoring', 'wait', 'certificate',
    'prometheus-tls', 'alertmanager-tls', 'grafana-tls', '--for=condition=Ready', '--timeout=3m'))
Invoke-Lab3Command kubectl ($kubectl + @('apply', '-f', (Join-Path $PSScriptRoot 'ingress')))
Invoke-Lab3Command kubectl ($kubectl + @('-n', 'monitoring', 'get', 'pod,certificate,ingress'))

Write-Host "Lab 3 kubeconfig is at $kubeconfig. See README.md for HTTPS checks."
