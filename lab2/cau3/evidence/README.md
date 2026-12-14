# Minh chứng Lab 2 Câu 3

Lưu ảnh chụp màn hình và log theo danh sách dưới. Chỉ ghi kết quả đã chạy thật, không tạo minh chứng giả.

## Danh sách ảnh/log

| Tên | Nội dung | Trạng thái |
| --- | --- | --- |
| `hinh_3_01_cicd_diagram.png` | Sơ đồ CI/CD | [x] |
| `hinh_3_02_test_coverage.png` | Test và coverage chạy cục bộ | [ ] ảnh; đã có `logs/local_test_coverage.log` |
| `hinh_3_03_docker_compose.png` | Docker Compose chạy 2 dịch vụ, gọi API thành công | [ ] ảnh; đã có `logs/local_docker_compose.log` |
| `hinh_3_04_ec2_k3s.png` | Stack EC2 và node k3s Ready | [ ] |
| `hinh_3_05_jenkins_config.png` | Cấu hình Jenkins: credentials (đã che), job, SonarQube server | [ ] |
| `hinh_3_06_pipeline_success.png` | Stage view pipeline xanh lần đầu | [ ] |
| `hinh_3_07_sonarqube_dashboard.png` | SonarQube dashboard + Quality Gate PASSED | [ ] |
| `hinh_3_08_dockerhub_tags.png` | Docker Hub hiển thị tag image | [ ] |
| `hinh_3_09_kubectl_pods.png` | `kubectl get all -n demo-app`, rollout status | [ ] |
| `hinh_3_10_app_working.png` | Gọi ứng dụng sau deploy (order → product) | [ ] |
| `hinh_3_11_new_version.png` | Sửa mã → build mới → tag mới → `/health` phiên bản mới | [ ] |
| `hinh_3_12_pipeline_fail.png` | Pipeline dừng khi test/Quality Gate thất bại | [ ] |
| `hinh_3_13_trivy_report.png` | Báo cáo Trivy (nếu làm) | [ ] |

## Thư mục logs/

Đã có, chạy trên máy cá nhân ngày 12/12/2026:
- `local_test_coverage.log`, `local_docker_compose.log`
- `dien_tap_local/` – diễn tập pipeline, **không phải kết quả trên AWS** (xem README trong thư mục)

Cần bổ sung console output Jenkins khi chạy trên EC2:
- `pipeline_first_run.log` – Lần chạy đầu tiên
- `pipeline_update.log` – Lần cập nhật mã
- `pipeline_fail.log` – Lần pipeline thất bại (nếu có)
