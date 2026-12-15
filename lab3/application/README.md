# Lab 3 · Ứng dụng microservices và metrics (Câu 3)

TV2 phụ trách phần này: ba dịch vụ chạy trong namespace `demo-app`, có metrics HTTP cho Prometheus và `ServiceMonitor` để Prometheus thu thập. Phần này chạy trên cluster `kind-lab3` và monitoring stack do TV1 dựng ([../monitoring/README.md](../monitoring/README.md)).

## Ứng dụng gồm gì

| Dịch vụ | Replica | Chức năng |
| --- | --- | --- |
| `api-gateway` | 2 | Cổng vào. Chuyển `/api/products*` đến Product Service, `/api/orders` đến Order Service. Có thêm `/api/slow` (chậm 0,3–1,2 s) và `/api/error` (luôn trả 500) để tạo dữ liệu thử. |
| `product-service` | 2 | `GET /products`, `GET /products/{id}` (danh sách sản phẩm mẫu). |
| `order-service` | 1 | `GET /orders`, `POST /orders` (gọi Product Service để lấy giá). Đơn hàng lưu trong bộ nhớ, mất khi Pod khởi động lại. |

Cả ba dịch vụ dùng chung một image (`nt548-lab3/app:1.0.0`, mã ở [src/main.py](src/main.py), chỉ dùng thư viện chuẩn của Python) và khác nhau ở biến môi trường `SERVICE_ROLE`. Mỗi dịch vụ lắng nghe cổng 8080 và có `/health` cùng `/metrics`.

```
Người dùng ──► api-gateway ──► product-service
                    └───────► order-service ──► product-service
```

## Metrics

| Metric | Loại | Nhãn | Ý nghĩa |
| --- | --- | --- | --- |
| `http_requests_total` | counter | `method`, `path`, `status` | Số request đã xử lý |
| `http_request_duration_seconds` | histogram (`_bucket`, `_sum`, `_count`) | `method`, `path`, `status` (+ `le`) | Độ trễ của request, giây |

- `status` là mã HTTP (`200`, `404`, `500`, ...). `path` là đường dẫn đã gom nhóm, ví dụ `/api/products/{id}`; đường dẫn không có trong ứng dụng được gom thành `other`.
- `/health` và `/metrics` không được tính vào hai metric trên, để probe của Kubernetes không làm sai request rate.
- Khi Prometheus thu thập qua `ServiceMonitor`, mỗi series có thêm nhãn `namespace`, `service`, `pod`, `job` (trùng tên Service), `instance`, `endpoint`.

## Cấu trúc thư mục

| Đường dẫn | Nội dung |
| --- | --- |
| `src/main.py` | Mã nguồn ba dịch vụ |
| `Dockerfile` | Đóng gói image (python:3.12-slim, chạy bằng user thường UID 10001) |
| `k8s/` | `namespace.yaml`, Deployment + Service của ba dịch vụ, `servicemonitor.yaml` |
| `scripts/` | `Deploy-App.ps1`, `Generate-Traffic.ps1`, `Check-App.ps1` |
| `evidence/` | Danh sách ảnh minh chứng và thư mục `screenshots/` |

## Yêu cầu

Cluster `kind-lab3` và release `monitoring` đã chạy (kiểm tra: `kubectl --kubeconfig $env:LOCALAPPDATA\NT548-Lab3\kubeconfig --context kind-lab3 -n monitoring get pods`). Máy chạy Docker Desktop (Linux containers), `kind`, `kubectl`. Nếu chưa có cluster, chạy `.\lab3\monitoring\Deploy-Lab3.ps1` trước.

## Triển khai

Từ gốc repository, PowerShell:

```powershell
.\lab3\application\scripts\Deploy-App.ps1
```

Script build image, nạp image vào cluster bằng `kind load docker-image` (không cần Docker Hub), áp dụng manifest rồi đợi các Deployment sẵn sàng. Chạy lại script khi sửa mã: Pod mới chỉ dùng image mới sau khi chạy `kubectl -n demo-app rollout restart deployment` cho từng Deployment.

Muốn đẩy image lên Docker Hub (tùy chọn): `docker tag nt548-lab3/app:1.0.0 <tai-khoan>/nt548-lab3-app:1.0.0`, `docker login`, `docker push <tai-khoan>/nt548-lab3-app:1.0.0`, rồi đổi trường `image` trong ba file `k8s/*-service.yaml`/`api-gateway.yaml` và bỏ `kind load`.

## Kiểm tra

```powershell
.\lab3\application\scripts\Check-App.ps1
```

Script in ra Pod/Service/ServiceMonitor trong `demo-app`, các dòng `http_request...` từ `/metrics` của từng dịch vụ và danh sách Target của Prometheus (`up = 1` là UP). Xem thủ công trên giao diện: mở `https://prometheus.lab3.local:8443/targets` (cần dòng `hosts` và tin cậy `root-ca.crt` như hướng dẫn của TV1), tìm nhóm `serviceMonitor/demo-app/lab3-microservices/0`.

Truy vấn mẫu trong Prometheus (trang Query) sau khi đã tạo traffic:

```promql
up{namespace="demo-app"}
sum by (status) (rate(http_requests_total[1m]))
sum(rate(http_requests_total{status=~"5.."}[1m])) / sum(rate(http_requests_total[1m]))
histogram_quantile(0.95, sum by (le) (rate(http_request_duration_seconds_bucket[5m])))
```

## Tạo traffic

```powershell
.\lab3\application\scripts\Generate-Traffic.ps1                                   # 120 s, 20% request lỗi
.\lab3\application\scripts\Generate-Traffic.ps1 -ErrorPercent 0                   # chỉ request bình thường
.\lab3\application\scripts\Generate-Traffic.ps1 -ErrorPercent 70 -DurationSeconds 300   # nhiều lỗi 5xx
```

Script tự mở kết nối tạm (`kubectl port-forward`) đến `api-gateway`, gửi request tốt (200/201) và request lỗi (500 từ `/api/error`, 404 từ sản phẩm không tồn tại, 400 từ đơn hàng sai), in thống kê theo mã HTTP rồi đóng kết nối.

## Thông số bàn giao cho TV3 và TV4

| Mục | Giá trị |
| --- | --- |
| Namespace ứng dụng | `demo-app` |
| Service (port có tên `http`, số 8080) | `api-gateway`, `product-service`, `order-service` |
| Deployment | trùng tên Service |
| Metrics endpoint | `/metrics` trên cổng `http` |
| Counter / Histogram | `http_requests_total`, `http_request_duration_seconds` |
| Nhãn của metric | `method`, `path`, `status` |
| Nhãn do Prometheus thêm | `namespace="demo-app"`, `job="<tên Service>"`, `service`, `pod` |
| ServiceMonitor | `lab3-microservices` trong `demo-app`, label `release: monitoring`, chu kỳ 15 s |
| Gây lỗi 5xx | `GET /api/error` qua gateway (hoặc `-ErrorPercent` của `Generate-Traffic.ps1`) |
| Làm ứng dụng ngừng phục vụ | `kubectl -n demo-app scale deployment/api-gateway --replicas=0` rồi `--replicas=2` để phục hồi |

Lưu ý cho rule `AppDown`: khi scale về 0 thì Target biến mất, `up` không còn series nào (không phải giá trị 0), nên rule nên dùng `absent(up{namespace="demo-app", job="api-gateway"})` hoặc `kube_deployment_status_replicas_available{namespace="demo-app"}`. Các biểu thức PromQL cần kiểm thử lại trên Prometheus của cluster.

## Dọn dẹp

```powershell
kubectl --kubeconfig $env:LOCALAPPDATA\NT548-Lab3\kubeconfig --context kind-lab3 delete -f .\lab3\application\k8s
```
