# Minh chứng Lab 3 · Câu 3

Ảnh chụp thật trên cluster `kind-lab3` được lưu trong `screenshots/` với đúng tên dưới đây. Chỉ thêm ảnh sau khi đã chạy và có kết quả thật.

| Tên file | Hình trong báo cáo | Nội dung |
| --- | --- | --- |
| `cau3-01-pods-svc-servicemonitor.png` | Hình 3.1 | Pod, Service và ServiceMonitor trong `demo-app` |
| `cau3-02-generate-traffic.png` | Hình 3.2 | Chạy `Generate-Traffic.ps1` và thống kê mã HTTP |
| `cau3-03-metrics-gateway.png` | Hình 3.3 | `/metrics` của api-gateway có `http_requests_total` và `http_request_duration_seconds` |
| `cau3-04-servicemonitor-yaml.png` | Hình 3.4 | ServiceMonitor có label `release: monitoring` và port `http` |
| `cau3-05-targets-up.png` | Hình 3.5 | Trang Targets của Prometheus, các target của `demo-app` ở trạng thái UP |
| `cau3-06-query-up.png` | Hình 3.6 | Truy vấn `up{namespace="demo-app"}` |
| `cau3-07-query-request-rate.png` | Hình 3.7 | Request rate theo `status` sau khi tạo traffic |
| `cau3-08-query-latency-p95.png` | Hình 3.8 | Truy vấn P95 latency |
