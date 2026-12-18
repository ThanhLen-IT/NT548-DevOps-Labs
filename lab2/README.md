# Lab 2 – Tự động hóa quy trình DevOps

Thư mục dành cho mã và tài liệu Lab 2 của nhóm 2, lớp NT548.R11. Câu 1 (GitHub Actions + Checkov) đã có mã và hướng dẫn tại [cau1/](cau1/README.md); kết quả chạy và ảnh minh chứng ở `cau1/evidence/`. Câu 3 (Jenkins, Kubernetes, SonarQube) có mã và hướng dẫn tại [cau3/](cau3/README.md); kết quả chạy và ảnh minh chứng ở `cau3/evidence/`. Câu 2 do Người 3 bổ sung.

## Phân công

| Người | Thành viên | Phần phụ trách |
| --- | --- | --- |
| 2 | Trần Anh Duy | Câu 1: GitHub Actions, Checkov; tổng hợp báo cáo Lab 2 |
| 3 | Cao Tài | Câu 2: CodeBuild, CodePipeline, cfn-lint, Taskcat |
| 4 | Phan Văn Duy | Câu 3: ứng dụng, Docker, Jenkins, Kubernetes, SonarQube |

## Các phần đã có

| Câu | Thư mục | Trạng thái |
| --- | --- | --- |
| 1 | [cau1/](cau1/README.md), `.github/workflows/lab2-terraform-pipeline.yml` | Đã chạy thật (apply 21, cập nhật 17, destroy 21); có minh chứng trong `cau1/evidence/` |
| 3 | [cau3/](cau3/README.md) | Đã chạy thật trên AWS (14–15/12/2026): build, test, SonarQube, Trivy, push Docker Hub, deploy k3s, tự kích hoạt bằng webhook; có minh chứng trong `cau3/evidence/`; hạ tầng đã xóa |

## Nhận mã Lab 1

- Terraform: [../lab1/terraform/](../lab1/terraform/README.md).
- CloudFormation: [../lab1/cloudformation/](../lab1/cloudformation/README.md).
- Hướng dẫn chạy và cấu hình: [../lab1/README.md](../lab1/README.md).
- Kết quả đã kiểm thử và trạng thái dọn tài nguyên: [../lab1/docs/README.md](../lab1/docs/README.md).

Các pipeline có thể tham chiếu mã hạ tầng bằng đường dẫn `lab1/terraform/` hoặc `lab1/cloudformation/` tính từ gốc repo. Workflow GitHub Actions đặt tại `.github/workflows/` ở gốc; các file buildspec, Jenkinsfile, Dockerfile, Kubernetes và hướng dẫn riêng đặt trong `lab2/` theo phần việc thực tế.

## Bàn giao mỗi phần

Mỗi thành viên tạo nhánh riêng từ `main`, bổ sung hướng dẫn chạy, cấu hình mẫu, kết quả kiểm thử, ảnh/log và cách dọn tài nguyên. Phối hợp với Lên khi cần sửa mã hạ tầng Lab 1. Không ghi hoàn thành hoặc PASS khi chưa có lần chạy và bằng chứng thật.
