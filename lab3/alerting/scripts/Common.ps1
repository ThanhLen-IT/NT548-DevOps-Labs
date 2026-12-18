# Biến và hàm dùng chung cho các script Câu 4. Không chạy trực tiếp; các script khác nạp bằng: . "$PSScriptRoot\Common.ps1"
$ErrorActionPreference = 'Stop'

$AlertingRoot = Split-Path $PSScriptRoot -Parent
$Lab3Root = Split-Path $AlertingRoot -Parent
$LabState = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'NT548-Lab3'
$Kubeconfig = Join-Path $LabState 'kubeconfig'
$Kubectl = @('--kubeconfig', $Kubeconfig, '--context', 'kind-lab3')
$Helm = @('--kubeconfig', $Kubeconfig, '--kube-context', 'kind-lab3')
$Utf8 = New-Object System.Text.UTF8Encoding $false

# Đường dẫn qua API server tới Prometheus và Alertmanager, không cần port-forward hay Ingress
$PrometheusApi = '/api/v1/namespaces/monitoring/services/prometheus-operated:9090/proxy'
$AlertmanagerApi = '/api/v1/namespaces/monitoring/services/alertmanager-operated:9093/proxy'
$Lab3Rules = @('Lab3AppDown', 'Lab3AppHighErrorRate', 'Lab3NodeCPUHigh')

function Invoke-Native {
    param([string]$File, [string[]]$Arguments)
    & $File @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$File thất bại, mã thoát $LASTEXITCODE." }
}

function Assert-Lab3Cluster {
    Get-Command kubectl -CommandType Application -ErrorAction Stop | Out-Null
    if (-not (Test-Path -LiteralPath $Kubeconfig -PathType Leaf)) {
        throw "Không thấy kubeconfig tại $Kubeconfig. Chạy lab3\monitoring\Deploy-Lab3.ps1 trước."
    }
}

# Gửi nội dung (YAML hoặc JSON) cho kubectl qua stdin, giữ đúng tiếng Việt và không ghi bí mật ra đĩa
function Invoke-KubectlStdin {
    param([string]$InputText, [string[]]$Arguments)
    $previous = $OutputEncoding
    try {
        $global:OutputEncoding = $Utf8
        $InputText | & kubectl @Kubectl @Arguments
        if ($LASTEXITCODE -ne 0) { throw "kubectl $($Arguments -join ' ') thất bại." }
    }
    finally { $global:OutputEncoding = $previous }
}

# GET một đường dẫn của API server và trả về đối tượng JSON
function Get-Lab3Json {
    param([string]$Path)
    $previous = [Console]::OutputEncoding
    try {
        [Console]::OutputEncoding = $Utf8
        $raw = & kubectl @Kubectl get --raw $Path
        if ($LASTEXITCODE -ne 0) { throw "Không đọc được $Path." }
    }
    finally { [Console]::OutputEncoding = $previous }
    return (($raw -join "`n") | ConvertFrom-Json)
}

# Trạng thái ba rule Lab3 trong Prometheus: inactive, pending hoặc firing
function Get-Lab3RuleState {
    $query = ($Lab3Rules | ForEach-Object { "rule_name[]=$_" }) -join '&'
    $data = Get-Lab3Json "$PrometheusApi/api/v1/rules?type=alert&$query"
    foreach ($group in $data.data.groups) {
        foreach ($rule in $group.rules) {
            $active = @($rule.alerts | Where-Object { $_ }).Count
            [pscustomobject]@{ Rule = $rule.name; State = $rule.state; Active = $active }
        }
    }
}
