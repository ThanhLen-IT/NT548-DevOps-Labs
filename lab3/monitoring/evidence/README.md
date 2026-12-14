# Kết quả kiểm tra Lab 3 Câu 1–2

Kiểm tra ngày 12/12/2026 trên cluster cục bộ `kind-lab3` (Kubernetes v1.35.0). Node `lab3-control-plane` ở trạng thái `Ready`.

## Câu 1 · Monitoring stack

| Helm release | Namespace | Chart | Trạng thái |
| --- | --- | --- | --- |
| monitoring | monitoring | kube-prometheus-stack-93.5.0 | deployed |

| Thành phần | Container sẵn sàng | Trạng thái Pod |
| --- | --- | --- |
| Prometheus | 2/2 | Running |
| Alertmanager | 2/2 | Running |
| Grafana | 3/3 | Running |
| Node Exporter | 1/1 | Running |
| kube-state-metrics | 1/1 | Running |
| Prometheus Operator | 1/1 | Running |

Đọc cấu hình trực tiếp từ Prometheus cho thấy cả `serviceMonitorSelector` và `ruleSelector` chọn label `release: monitoring`. Hai selector namespace có giá trị `{}`.

## Câu 2 · Cilium Ingress và HTTPS

- `cilium-dbg status` báo Cilium 1.20.5 `Ok`, kube-proxy replacement bật và tệp CNI `05-cilium.conflist` được ghi thành công.
- IngressClass `cilium` có controller `cilium.io/ingress-controller`. Cả ba Ingress sử dụng class này.
- Helm báo cert-manager v1.20.5 ở trạng thái `deployed`. Hai ClusterIssuer `lab3-selfsigned` và `lab3-ca` đều `Ready=True`.

Curl trên máy chạy Docker xác minh chuỗi tin cậy và hostname bằng chứng chỉ CA công khai của Lab 3.

| Chứng chỉ | Ready | Kiểm tra dịch vụ | Kiểm tra trang HTML |
| --- | --- | --- | --- |
| prometheus-tls | True | `/-/ready` → HTTP 200 | `https://prometheus.lab3.local:8443/query` → HTTP 200 |
| alertmanager-tls | True | `/-/ready` → HTTP 200 | `https://alertmanager.lab3.local:8443/` → HTTP 200 |
| grafana-tls | True | `/api/health` → HTTP 200, database `ok` | `https://grafana.lab3.local:8443/login` → HTTP 200 |

### Ảnh chụp trực tiếp PowerShell

- [Helm release và các Pod monitoring](screenshots/terminal-cau1-helm-pods.png)
- [Cilium CNI và IngressClass](screenshots/terminal-cau2-cilium.png)
- [ClusterIssuer, Certificate và Ingress](screenshots/terminal-cau2-issuer-ingress.png)
- [Kết quả HTTP 200 qua HTTPS](screenshots/terminal-cau2-https.png)

### Ảnh giao diện qua HTTPS

- [Prometheus Targets](screenshots/prometheus-https.png) hiển thị các target monitoring xuất hiện trong ảnh ở trạng thái `UP`.
- [Alertmanager Alerts](screenshots/alertmanager-https.png) hiển thị giao diện và các nhóm cảnh báo đang có trên cluster.
- [Grafana Login](screenshots/grafana-https.png) hiển thị trang đăng nhập qua Ingress.
