# Lab 3 · Monitoring Kubernetes và HTTPS

TV1 phụ trách Câu 1 và Câu 2. Môi trường nghiệm thu là cluster `kind` riêng tên `lab3`, chạy một node Kubernetes 1.35.0 với Cilium CNI. Ba giao diện dùng chung cổng HTTPS 8443 và chọn backend theo hostname. Cổng Kubernetes API và cổng HTTPS chỉ bind vào loopback của máy chạy Docker. Các thành viên tích hợp trên máy nghiệm thu hoặc dựng lại cấu hình này trên máy mình.

## Công cụ và phiên bản

| Công cụ hoặc chart | Phiên bản dùng cho cấu hình này |
| --- | --- |
| Docker Desktop trên Windows | Linux containers, WSL 2 và cgroup v2 |
| kind và kubectl | kind 0.31.0, kubectl 1.35.x |
| Helm | 3.18.6 |
| Cilium | 1.20.5 |
| kube-prometheus-stack | 93.5.0 |
| cert-manager | v1.20.5 |

Cài công cụ và mở Docker Desktop trước khi triển khai. Kiểm tra `docker info` trả về Linux containers. Cần kết nối đến các registry và kho chart để tải image. [Docker Desktop trên Windows](https://docs.docker.com/desktop/setup/install/windows-install/) · [kind v0.31.0](https://github.com/kubernetes-sigs/kind/releases/tag/v0.31.0) · [Cilium trên kind](https://docs.cilium.io/en/stable/installation/kind/)

## Triển khai từ gốc repo

```powershell
.\lab3\monitoring\Deploy-Lab3.ps1
```

Script tạo cluster và lưu kubeconfig riêng tại `%LOCALAPPDATA%\NT548-Lab3\kubeconfig`. Lần chạy đầu cần tải image. Nếu một bước bị lỗi, xử lý nguyên nhân rồi chạy lại script trên cùng Docker context. Script cài Cilium, monitoring stack, cert-manager, chứng chỉ và Ingress theo thứ tự. Mật khẩu Grafana được tạo khi khởi tạo Secret trong cluster.

`lab3-selfsigned` cấp chứng chỉ CA gốc cho Lab 3. `lab3-ca` dùng CA đó để cấp ba chứng chỉ riêng theo hostname. Khi kiểm thử HTTPS, trích xuất chứng chỉ CA công khai và xác minh chuỗi tin cậy cùng hostname. Với curl trên Windows, `--ssl-revoke-best-effort` cho phép kiểm tra CA nội bộ khi không có điểm cung cấp danh sách thu hồi chứng chỉ. [SelfSigned issuer](https://cert-manager.io/docs/configuration/selfsigned/) · [Cilium Ingress host network](https://docs.cilium.io/en/stable/network/servicemesh/ingress/#host-network-mode) · [curl trên Windows](https://curl.se/docs/manpage.html#--ssl-revoke-best-effort)

## Kiểm tra Câu 1 và Câu 2

```powershell
$labState = Join-Path $env:LOCALAPPDATA 'NT548-Lab3'
$labKubeconfig = Join-Path $labState 'kubeconfig'
$labKubectl = @('--kubeconfig', $labKubeconfig, '--context', 'kind-lab3')

kubectl @labKubectl get nodes
kubectl @labKubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg status
kubectl @labKubectl get ingressclass cilium
helm --kubeconfig $labKubeconfig --kube-context kind-lab3 list -A
kubectl @labKubectl -n monitoring get pods,svc
kubectl @labKubectl get clusterissuer lab3-selfsigned lab3-ca
kubectl @labKubectl -n monitoring get certificate,ingress

$encodedCa = kubectl @labKubectl -n cert-manager get secret lab3-root-ca -o 'jsonpath={.data.tls\.crt}'
if ($LASTEXITCODE -ne 0 -or -not $encodedCa) { throw 'Lab 3 root CA is unavailable.' }
$caFile = Join-Path $labState 'root-ca.crt'
[IO.File]::WriteAllBytes($caFile, [Convert]::FromBase64String($encodedCa))

$checks = [ordered]@{ prometheus = '/-/ready'; alertmanager = '/-/ready'; grafana = '/api/health' }
foreach ($site in $checks.Keys) {
    $labHost = "$site.lab3.local"
    curl.exe --fail --silent --show-error --noproxy '*' --ssl-revoke-best-effort --cacert $caFile `
        --resolve "${labHost}:8443:127.0.0.1" "https://${labHost}:8443$($checks[$site])"
    if ($LASTEXITCODE -ne 0) { throw "HTTPS check failed for $labHost." }
}
```

Để mở UI trong trình duyệt trên máy chạy Docker, thêm ba tên `prometheus.lab3.local`, `alertmanager.lab3.local` và `grafana.lab3.local` vào tệp `hosts`, trỏ về `127.0.0.1`. Tin cậy `root-ca.crt` trong môi trường thử nghiệm, rồi mở từng hostname trên cổng `8443`. Với Grafana, dùng tài khoản `admin` và lấy mật khẩu trong phiên riêng vì lệnh in giá trị bí mật ra màn hình.

```powershell
$encodedPassword = kubectl @labKubectl -n monitoring get secret lab3-grafana-admin -o 'jsonpath={.data.admin-password}'
[Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($encodedPassword))
```

Khi nghiệm thu, lưu ảnh hoặc log Helm release, các Pod monitoring, trạng thái Cilium và IngressClass, ba Certificate `Ready`, kết quả kiểm tra HTTPS và ảnh ba giao diện. Giữ kubeconfig, Secret và mật khẩu ngoài repository và ảnh minh chứng.

[Kết quả kiểm tra thực tế ngày 12/12/2026](evidence/README.md).

## Thông số tích hợp

| Thành viên | Cấu hình dùng chung |
| --- | --- |
| TV2 | Namespace ứng dụng đề xuất `demo-app`. `ServiceMonitor` mang label `release: monitoring`. Cấu hình Prometheus cho phép chọn tài nguyên từ mọi namespace. TV2 xác nhận named port và Target `UP`. |
| TV3 | `PrometheusRule` mang label `release: monitoring`. Alertmanager chạy trong namespace `monitoring`. Phối hợp TV1 khi nạp cấu hình thông báo và Secret Slack/Email. |
| TV4 | Nguồn dữ liệu Grafana có UID `prometheus`. Đặt ConfigMap dashboard trong namespace `monitoring` với label `grafana_dashboard: "1"`. Mỗi khóa chứa nội dung một dashboard JSON. |

Đọc selector trực tiếp từ Prometheus sau khi triển khai.

```powershell
kubectl @labKubectl -n monitoring get prometheus lab3-monitoring-prometheus -o yaml
```
