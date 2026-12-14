# Minh chứng Lab 2 Câu 3

Ảnh và log của các lần chạy thật. Hình 3.2, 3.3 chụp trên máy cá nhân; hình 3.4 đến 3.13 chụp khi chạy trên AWS ngày 14–15/12/2026. Mã tài khoản AWS và email trong ảnh đã được che. Hạ tầng đã xóa nên các địa chỉ IP chỉ dùng để đối chiếu.

## Ảnh

| File | Nội dung |
| --- | --- |
| `hinh_3_01_cicd_diagram.png` | Sơ đồ CI/CD |
| `hinh_3_02_test_coverage_a.png`, `_b.png` | Test và coverage: `order-service`, `product-service` |
| `hinh_3_03_docker_compose.png` | Docker Compose chạy hai dịch vụ, smoke test đạt |
| `hinh_3_04_ec2_k3s_a.png`, `_b.png`, `_c.png` | Stack CloudFormation hoàn tất; node k3s Ready; Outputs của stack |
| `hinh_3_05_jenkins_config_a.png`, `_b.png`, `_c1.png`, `_c2.png` | Jenkins: credentials, SonarQube server, cấu hình job |
| `hinh_3_06_pipeline_success.png` | Build 2 thành công cả 9 stage |
| `hinh_3_07_sonarqube_dashboard.png` | SonarQube: Quality Gate Passed |
| `hinh_3_08_dockerhub_tags1.png`, `tags2.png` | Tag image trên Docker Hub: `order-service`, `product-service` |
| `hinh_3_09_kubectl_pods.png` | Deployment, Pod, Service trong namespace `demo-app` |
| `hinh_3_10_app_working.png` | Gọi ứng dụng từ bên ngoài (order → product) |
| `hinh_3_11_new_version_a.png`, `_b.png` | Build 3 sau khi thêm `p4`; `/health` trả phiên bản mới |
| `hinh_3_12_pipeline_fail_a.png`, `_b.png`, `_c.png` | Build 4 dừng ở stage Test; ứng dụng giữ phiên bản cũ; build 5 thành công sau khi hoàn tác |
| `hinh_3_13_trivy_report.png` | Báo cáo Trivy của `order-service` (build 2) |

## Log

| File | Nội dung |
| --- | --- |
| `logs/pipeline_first_run.log` | Build 2: thành công |
| `logs/pipeline_update.log` | Build 3: webhook tự kích hoạt, cập nhật phiên bản |
| `logs/pipeline_fail.log` | Build 4: test thất bại, pipeline dừng |
| `logs/pipeline_after_revert.log` | Build 5: thành công sau khi hoàn tác |
| `logs/local_test_coverage.log`, `logs/local_docker_compose.log` | Chạy trên máy cá nhân ngày 12/12/2026 |
| `logs/dien_tap_local/` | Diễn tập pipeline trên máy cá nhân, **không phải kết quả trên AWS** (xem [README](logs/dien_tap_local/README.md)) |
