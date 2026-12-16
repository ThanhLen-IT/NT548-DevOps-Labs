# Minh chứng Câu 4

Kết quả chạy ngày 17/12/2026 trên cluster `kind-lab3` (chart kube-prometheus-stack 93.5.0), ứng dụng của TV2, Slack workspace của nhóm và Gmail thật. Địa chỉ email cá nhân trong ảnh đã được che; ảnh và log không chứa webhook hay mật khẩu.

## Kết quả

| Rule | Cách gây lỗi | Giá trị khi *Firing* | Slack | Email |
| --- | --- | --- | --- | --- |
| `Lab3AppDown` | `Start-Scenario.ps1 AppDown`: `order-service` về 0 Pod | 0 Pod sẵn sàng | `[FIRING]`, `[RESOLVED]` | `[FIRING]`, `[RESOLVED]` |
| `Lab3AppHighErrorRate` | `Start-Scenario.ps1 ErrorRate`: gọi xen kẽ `/api/products` và `/api/error` | 49,7% lỗi 5xx ở `api-gateway` | `[FIRING]`, `[RESOLVED]` | `[FIRING]`, `[RESOLVED]` |
| `Lab3NodeCPUHigh` | `Start-Scenario.ps1 NodeCpu`: Job dùng hết CPU node | CPU 99,9% | `[FIRING]`, `[RESOLVED]` | `[FIRING]`, `[RESOLVED]` |

Sau khi phục hồi, cả ba rule về *Inactive*. `Get-AlertStatus.ps1` ghi nhận Slack và Email mỗi kênh gửi thành công 8 lần, 0 lỗi (2 tin thử của `Send-TestAlert.ps1` và 2 tin cho mỗi kịch bản).

## Ảnh

| Hình | File | Nội dung |
| --- | --- | --- |
| 4.1 | `hinh_4_01_alert_flow.png` | Sơ đồ luồng cảnh báo |
| 4.2 | `hinh_4_02_apply.png` | `Apply-Alerting.ps1` chạy xong, ba rule *inactive* |
| 4.3 | `hinh_4_03_rules_secret.png` | `PrometheusRule` có nhãn `release=monitoring`; Secret `alertmanager-lab3` có ba key, không hiện giá trị |
| 4.4 | `hinh_4_04_rules_inactive_a.png`, `_b.png` | Ba rule đã nạp trong Prometheus, đủ `expr`, `for`, nhãn, annotation |
| 4.5 | `hinh_4_05_appdown_firing.png` | `Lab3AppDown` *Firing* cho `order-service` |
| 4.6 | `hinh_4_06_errorrate_firing.png` | `Lab3AppHighErrorRate` *Firing* cho `api-gateway` |
| 4.7 | `hinh_4_07_nodecpu_firing.png` | `Lab3NodeCPUHigh` *Firing* |
| 4.8 | `hinh_4_08_alertmanager.png` | Alertmanager giữ `Lab3AppDown`, receiver `slack-and-email` |
| 4.9 | `hinh_4_09_slack_a.png`, `_b.png` | Tin `[FIRING]` và `[RESOLVED]` của ba cảnh báo trên kênh `#lab3-alerts` |
| 4.10 | `hinh_4_10_email.png`, `_b.png` | Hộp thư Gmail và nội dung email `[FIRING] Lab3AppDown` |
| 4.11 | `hinh_4_11_recovered.png`, `_b.png` | Ba rule về *Inactive*; số lần gửi thành công của Slack, Email |

## Log

`logs/cau4_thuc_hien.log`: transcript PowerShell của lần chạy (`Test-Alerting.ps1`, `Apply-Alerting.ps1`, `Send-TestAlert.ps1`, ba kịch bản và `Get-AlertStatus.ps1`). Windows PowerShell 5.1 không ghi output của chương trình ngoài như `kubectl`, `helm` vào transcript; phần đó có trong ảnh.
