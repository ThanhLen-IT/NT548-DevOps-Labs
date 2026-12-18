<#
.SYNOPSIS
  Gây sự cố để một rule Lab3 chuyển sang Firing, rồi phục hồi.
.DESCRIPTION
  AppDown   : đưa một Deployment trong demo-app về 0 Pod (mặc định order-service).
  ErrorRate : chạy một Pod trong cluster gọi liên tục api-gateway, xen kẽ /api/products (200)
              và /api/error (500), nên khoảng 50% request tới api-gateway trả 5xx.
  NodeCpu   : chạy Job dùng hết CPU của node trong tối đa 10 phút. Máy sẽ chậm đi trong lúc chạy.
  Chạy từng kịch bản một và theo dõi bằng Get-AlertStatus.ps1 -Watch.
.EXAMPLE
  .\lab3\alerting\scripts\Start-Scenario.ps1 AppDown
  .\lab3\alerting\scripts\Start-Scenario.ps1 AppDown -Stop
  .\lab3\alerting\scripts\Start-Scenario.ps1 ErrorRate
  .\lab3\alerting\scripts\Start-Scenario.ps1 NodeCpu -Stop
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('AppDown', 'ErrorRate', 'NodeCpu')][string]$Scenario,
    [switch]$Stop,
    [string]$Deployment = 'order-service'
)

. "$PSScriptRoot\Common.ps1"
Assert-Lab3Cluster
$note = 'lab3-original-replicas'   # annotation ghi số Pod ban đầu để phục hồi đúng

switch ($Scenario) {
    'AppDown' {
        $current = & kubectl @Kubectl -n demo-app get deployment $Deployment -o 'jsonpath={.spec.replicas}'
        if ($LASTEXITCODE -ne 0) { throw "Không thấy Deployment $Deployment trong demo-app." }
        if (-not $Stop) {
            if ([int]$current -eq 0) { throw "$Deployment đang ở 0 Pod." }
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'annotate', 'deployment', $Deployment, "$note=$current", '--overwrite'))
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'scale', 'deployment', $Deployment, '--replicas=0'))
            Write-Host "Đã đưa $Deployment về 0 Pod. Lab3AppDown chuyển sang Firing sau khoảng 1,5–2 phút." -ForegroundColor Green
        }
        else {
            $original = & kubectl @Kubectl -n demo-app get deployment $Deployment -o "jsonpath={.metadata.annotations.$note}"
            if (-not $original) { $original = 1 }
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'scale', 'deployment', $Deployment, "--replicas=$original"))
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'annotate', 'deployment', $Deployment, "$note-"))
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'rollout', 'status', "deployment/$Deployment", '--timeout=2m'))
            Write-Host "Đã phục hồi $Deployment về $original Pod. Cảnh báo hết sau khoảng 1 phút." -ForegroundColor Green
        }
    }
    'ErrorRate' {
        if (-not $Stop) {
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'get', 'service', 'api-gateway', '-o', 'name'))
            Invoke-KubectlStdin @'
apiVersion: v1
kind: Pod
metadata:
  name: lab3-error-traffic
  namespace: demo-app
  labels:
    app.kubernetes.io/part-of: lab3-alerting
spec:
  restartPolicy: Never
  terminationGracePeriodSeconds: 1
  activeDeadlineSeconds: 900
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
  containers:
    - name: curl
      image: curlimages/curl:8.15.0
      env:
        - name: BASE
          value: http://api-gateway.demo-app:8080
      command: ["sh", "-c"]
      args:
        - |
          while true; do
            curl -s -o /dev/null -m 5 "$BASE/api/products"
            curl -s -o /dev/null -m 5 "$BASE/api/error"
            sleep 0.5
          done
      resources:
        requests: { cpu: 10m, memory: 16Mi }
        limits: { cpu: 100m, memory: 32Mi }
'@ @('apply', '-f', '-')
            Write-Host 'Đang tạo khoảng 50% lỗi 5xx tới api-gateway (tự dừng sau 15 phút).' -ForegroundColor Green
            Write-Host 'Lab3AppHighErrorRate chuyển sang Firing sau khoảng 2–3 phút.'
        }
        else {
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'delete', 'pod', 'lab3-error-traffic', '--ignore-not-found', '--wait=true'))
            Write-Host 'Đã dừng. Cảnh báo hết sau khoảng 2–3 phút, khi cửa sổ 2 phút không còn lỗi.' -ForegroundColor Green
        }
    }
    'NodeCpu' {
        if (-not $Stop) {
            Invoke-KubectlStdin @'
apiVersion: batch/v1
kind: Job
metadata:
  name: lab3-cpu-stress
  namespace: demo-app
  labels:
    app.kubernetes.io/part-of: lab3-alerting
spec:
  activeDeadlineSeconds: 600
  backoffLimit: 0
  template:
    metadata:
      labels:
        app.kubernetes.io/part-of: lab3-alerting
    spec:
      restartPolicy: Never
      terminationGracePeriodSeconds: 1
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
      containers:
        - name: stress
          image: busybox:1.37
          # Mỗi nhân CPU một vòng lặp vô hạn; không đặt limit để dùng hết CPU của node
          command: ["sh", "-c", "for i in $(seq $(nproc)); do while :; do :; done & done; wait"]
          resources:
            requests: { cpu: 10m, memory: 16Mi }
'@ @('apply', '-f', '-')
            Write-Host 'Đang chạy tải CPU (tự dừng sau 10 phút). Lab3NodeCPUHigh chuyển sang Firing sau khoảng 3–4 phút.' -ForegroundColor Green
        }
        else {
            Invoke-Native kubectl ($Kubectl + @('-n', 'demo-app', 'delete', 'job', 'lab3-cpu-stress', '--ignore-not-found',
                '--cascade=foreground', '--wait=true'))
            Write-Host 'Đã dừng tải CPU. Cảnh báo hết sau khoảng 2 phút.' -ForegroundColor Green
        }
    }
}
