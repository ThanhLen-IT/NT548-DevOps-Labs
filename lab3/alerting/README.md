# Lab 3 · Cảnh báo với PrometheusRule và Alertmanager (Câu 4)

TV3 phụ trách phần này: ba cảnh báo bằng `PrometheusRule`, Alertmanager gửi thông báo qua Slack và Email, bí mật lưu trong Kubernetes Secret. Phần này chạy trên cluster `kind-lab3` và release `monitoring` của TV1 ([../monitoring/README.md](../monitoring/README.md)), với ứng dụng của TV2 ([../application/README.md](../application/README.md)).

> **Trạng thái (17/12/2026):** đã chạy trên cluster `kind-lab3` cùng ứng dụng của TV2, với Slack và Gmail thật. Cả ba rule chuyển sang *Firing* khi gây lỗi rồi về *Inactive* sau khi phục hồi; mỗi sự cố có tin `[FIRING]` và `[RESOLVED]` trên Slack và Email. Kết quả và minh chứng: [evidence/](evidence/README.md).

![Luồng cảnh báo](evidence/hinh_4_01_alert_flow.png)

## Nội dung thư mục

| Đường dẫn | Nội dung |
| --- | --- |
| `prometheus-rules.yaml` | `PrometheusRule` `lab3-alert-rules` gồm ba rule |
| `alertmanager.yaml` | Định tuyến và mẫu thông báo Slack, Email; không chứa bí mật |
| `alertmanager-values.yaml` | Values bổ sung cho release `monitoring`: Alertmanager đọc cấu hình từ Secret `alertmanager-lab3` |
| `.env.example` | Mẫu khai báo Slack và SMTP. Bản thật là `.env`, Git đã bỏ qua |
| `secret.example.yaml` | Cấu trúc Secret với giá trị giả, chỉ để tham khảo |
| `scripts/` | `Apply-Alerting.ps1`, `Send-TestAlert.ps1`, `Start-Scenario.ps1`, `Get-AlertStatus.ps1`, `Test-Alerting.ps1` |
| `tests/rules.test.yaml` | Test ba rule bằng `promtool` với dữ liệu giả |
| `evidence/` | Sơ đồ luồng cảnh báo và danh sách minh chứng |

## Ba cảnh báo

| Rule | Điều kiện | `for` | `severity` | Metric dùng |
| --- | --- | --- | --- | --- |
| `Lab3AppDown` | Một Deployment trong `demo-app` không còn Pod sẵn sàng | 1 phút | critical | `kube_deployment_status_replicas_available` (kube-state-metrics) |
| `Lab3AppHighErrorRate` | Request trả 5xx của một Service vượt 10% tổng request, tính trong 2 phút | 1 phút | warning | `http_requests_total` (ứng dụng của TV2) |
| `Lab3NodeCPUHigh` | CPU trung bình mọi nhân của node vượt 80%, tính trong 2 phút | 2 phút | warning | `node_cpu_seconds_total` (Node Exporter) |

- Mỗi rule có `expr`, `for`, `labels` (`severity`, `lab: lab3`) và `annotations` (`summary`, `description`). Tên rule có tiền tố `Lab3` nên không trùng rule có sẵn của chart.
- `PrometheusRule` mang nhãn `release: monitoring`, khớp `ruleSelector` trong [../monitoring/values.yaml](../monitoring/values.yaml).
- `Lab3AppHighErrorRate` gộp theo `namespace` và `service`. Nhãn `service` do ServiceMonitor gắn, `status` do ứng dụng ghi. Lỗi 4xx như 404, 400 không tính là lỗi máy chủ.
- `for` được đặt ngắn để demo trong vài phút. Khi dùng thật nên tăng lên 5–10 phút để tránh báo nhầm.

## Cách Alertmanager gửi thông báo

- Route gốc gửi tới receiver `null`, chỉ cảnh báo có nhãn `lab="lab3"` đi tới receiver `slack-and-email`. Các cảnh báo mặc định của chart vẫn xem được trên giao diện nhưng không gửi đi.
- Slack nhận tin qua Incoming Webhook; Email gửi qua SMTP (Gmail, cổng 587, STARTTLS). Cả hai có `send_resolved: true` nên gửi cả tin `[FIRING]` lẫn `[RESOLVED]`.
- Secret `alertmanager-lab3` (namespace `monitoring`) có ba key: `alertmanager.yaml`, `slack_webhook_url`, `smtp_password`. Prometheus Operator mount Secret vào `/etc/alertmanager/config`. Alertmanager đọc webhook và mật khẩu qua `slack_api_url_file`, `smtp_auth_password_file`, nên hai giá trị này không nằm trong file cấu hình hay `values.yaml`.
- `Apply-Alerting.ps1` chạy `helm upgrade` release `monitoring` với `values.yaml` của TV1 cộng `alertmanager-values.yaml`, không sửa file của TV1. Chạy lại `Deploy-Lab3.ps1` sẽ đưa Alertmanager về cấu hình mặc định; khi đó chạy lại `Apply-Alerting.ps1`.

## Yêu cầu

- Cluster `kind-lab3` và release `monitoring` đã chạy (`.\lab3\monitoring\Deploy-Lab3.ps1`).
- Ứng dụng của TV2 đã triển khai (`.\lab3\application\scripts\Deploy-App.ps1`).
- `kubectl`, `helm` 3.x; Docker Desktop đang chạy (cần cho `Test-Alerting.ps1` nếu máy không có `promtool`, `amtool`).
- Một kênh Slack và một tài khoản Gmail bật xác minh 2 bước.

Mọi lệnh dưới đây chạy bằng PowerShell từ gốc repository.

## Cài đặt

### 1. Lấy thông tin Slack và Email

1. Slack: vào <https://api.slack.com/apps> → *Create New App* → *From scratch* → *Incoming Webhooks* → bật → *Add New Webhook to Workspace* → chọn kênh → chép URL.
2. Gmail: tạo mật khẩu ứng dụng tại <https://myaccount.google.com/apppasswords>. Không dùng mật khẩu đăng nhập.
3. Tạo file `.env`, điền giá trị không đặt trong dấu nháy:

```powershell
Copy-Item .\lab3\alerting\.env.example .\lab3\alerting\.env
notepad .\lab3\alerting\.env
```

`SMTP_FROM` và `SMTP_USERNAME` là địa chỉ Gmail gửi. `EMAIL_TO` là địa chỉ nhận, nhiều địa chỉ cách nhau bằng dấu phẩy.

### 2. Kiểm tra offline

```powershell
.\lab3\alerting\scripts\Test-Alerting.ps1
```

Script kiểm tra cú pháp ba rule, chạy `tests/rules.test.yaml` bằng `promtool` và kiểm tra `alertmanager.yaml` bằng `amtool`. Kết quả phải là `Đạt cả ba bước kiểm tra.`

### 3. Áp dụng lên cluster

```powershell
.\lab3\alerting\scripts\Apply-Alerting.ps1
```

Script lần lượt: đọc `.env`, tạo Secret `alertmanager-lab3` qua stdin (không ghi bí mật ra đĩa), áp dụng `prometheus-rules.yaml`, `helm upgrade` release `monitoring`, rồi chờ Prometheus nạp đủ ba rule và Alertmanager nạp receiver `slack-and-email`. Sửa `.env` về sau thì chạy `Apply-Alerting.ps1 -SkipHelm`.

### 4. Thử kênh thông báo

```powershell
.\lab3\alerting\scripts\Send-TestAlert.ps1
.\lab3\alerting\scripts\Get-AlertStatus.ps1
.\lab3\alerting\scripts\Send-TestAlert.ps1 -Resolve
```

`Send-TestAlert.ps1` gửi cảnh báo `Lab3TestNotification` thẳng vào API của Alertmanager (chạy `wget` bên trong Pod Alertmanager), không qua Prometheus. Slack và Email phải nhận tin `[FIRING]`, sau khoảng 1 phút là tin `[RESOLVED]`. `Get-AlertStatus.ps1` in số lần gọi Slack và SMTP thành công, thất bại (metric `alertmanager_notification_requests_total`); lần gọi lỗi được thử lại nên số lỗi có thể lớn hơn số tin. Làm bước này trước khi gây sự cố để tách lỗi cấu hình thông báo khỏi lỗi rule.

## Gây sự cố và phục hồi

Chạy từng kịch bản một. Mở một cửa sổ PowerShell khác để theo dõi:

```powershell
.\lab3\alerting\scripts\Get-AlertStatus.ps1 -Watch
```

| Rule | Gây sự cố | Phục hồi | Thời gian tới Firing |
| --- | --- | --- | --- |
| `Lab3AppDown` | `Start-Scenario.ps1 AppDown` (đưa `order-service` về 0 Pod) | `Start-Scenario.ps1 AppDown -Stop` | 1,5–2 phút |
| `Lab3AppHighErrorRate` | `Start-Scenario.ps1 ErrorRate` (Pod gọi xen kẽ `/api/products` và `/api/error`, khoảng 50% lỗi 500 ở `api-gateway`) | `Start-Scenario.ps1 ErrorRate -Stop` | 2–3 phút |
| `Lab3NodeCPUHigh` | `Start-Scenario.ps1 NodeCpu` (Job dùng hết CPU, tự dừng sau 10 phút) | `Start-Scenario.ps1 NodeCpu -Stop` | 3–4 phút |

Các lệnh trên đặt trước bằng `.\lab3\alerting\scripts\`. Chọn Deployment khác cho `AppDown` bằng `-Deployment api-gateway`. Kịch bản `NodeCpu` làm cả máy chậm đi vì node của kind dùng chung CPU với Docker Desktop.

Theo dõi trên giao diện qua HTTPS của TV1: `https://prometheus.lab3.local:8443/alerts` (lọc `Lab3`) và `https://alertmanager.lab3.local:8443` (lọc `lab="lab3"`). Rule đi từ *Inactive* sang *Pending* rồi *Firing*; sau khi phục hồi trở lại *Inactive*, và Slack, Email nhận tin `[RESOLVED]`.

## Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| `Apply-Alerting.ps1` báo Prometheus chưa nạp đủ ba rule | So nhãn `release` với `kubectl @labKubectl -n monitoring get prometheus lab3-monitoring-prometheus -o jsonpath='{.spec.ruleSelector}'` |
| Báo Alertmanager chưa nạp cấu hình Slack/Email | Xem `kubectl @labKubectl -n monitoring logs deploy/lab3-monitoring-operator --tail=50`; kiểm tra Secret `alertmanager-lab3` có đủ ba key |
| Rule *Firing* nhưng không có tin, `Get-AlertStatus.ps1` báo lỗi gửi | `kubectl @labKubectl -n monitoring logs alertmanager-lab3-monitoring-alertmanager-0 -c alertmanager --tail=50`; kiểm tra webhook, mật khẩu ứng dụng Gmail, thư mục Spam |
| `Lab3AppHighErrorRate` luôn *Inactive* | Trong Prometheus truy vấn `http_requests_total{namespace="demo-app", status=~"5.."}`; Pod `lab3-error-traffic` phải đang chạy |
| `Lab3NodeCPUHigh` không lên 80% | Docker Desktop đang giới hạn CPU thấp hơn số nhân node thấy; truy vấn `100 * (1 - avg(rate(node_cpu_seconds_total{mode="idle"}[2m])))` để xem mức thật |

`$labKubectl` là `@('--kubeconfig', "$env:LOCALAPPDATA\NT548-Lab3\kubeconfig", '--context', 'kind-lab3')` như hướng dẫn của TV1.

## Dọn dẹp

```powershell
$labKubeconfig = Join-Path $env:LOCALAPPDATA 'NT548-Lab3\kubeconfig'
$labKubectl = @('--kubeconfig', $labKubeconfig, '--context', 'kind-lab3')
.\lab3\alerting\scripts\Start-Scenario.ps1 ErrorRate -Stop
.\lab3\alerting\scripts\Start-Scenario.ps1 NodeCpu -Stop
kubectl @labKubectl delete -f .\lab3\alerting\prometheus-rules.yaml
helm --kubeconfig $labKubeconfig --kube-context kind-lab3 upgrade monitoring kube-prometheus-stack `
  --repo https://prometheus-community.github.io/helm-charts --version 93.5.0 `
  --namespace monitoring --values .\lab3\monitoring\values.yaml --wait
kubectl @labKubectl -n monitoring delete secret alertmanager-lab3
```

`helm upgrade` trả Alertmanager về cấu hình mặc định của TV1 trước khi xóa Secret. Cuối cùng thu hồi webhook Slack và xóa mật khẩu ứng dụng Gmail.
