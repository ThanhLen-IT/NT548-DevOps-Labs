# Lab 2 – Tự động hóa quy trình DevOps

Thư mục dành cho mã và tài liệu Lab 2 của nhóm 2, lớp NT548.R11. Nội dung Lab 2 chưa được triển khai trong lần bàn giao Lab 1.

## Phân công

| Người | Thành viên | Phần phụ trách |
| --- | --- | --- |
| 2 | Trần Anh Duy | Câu 1: GitHub Actions, Checkov; tổng hợp báo cáo Lab 2 |
| 3 | Cao Tài | Câu 2: CodeBuild, CodePipeline, cfn-lint, Taskcat |
| 4 | Phan Văn Duy | Câu 3: ứng dụng, Docker, Jenkins, Kubernetes, SonarQube |

## Nhận mã Lab 1

- Terraform: [../lab1/terraform/](../lab1/terraform/README.md).
- CloudFormation: [../lab1/cloudformation/](../lab1/cloudformation/README.md).
- Hướng dẫn chạy và cấu hình: [../lab1/README.md](../lab1/README.md).
- Kết quả đã kiểm thử và trạng thái dọn tài nguyên: [../lab1/docs/README.md](../lab1/docs/README.md).

Các pipeline có thể tham chiếu mã hạ tầng bằng đường dẫn `lab1/terraform/` hoặc `lab1/cloudformation/` tính từ gốc repo. Workflow GitHub Actions đặt tại `.github/workflows/` ở gốc; các file buildspec, Jenkinsfile, Dockerfile, Kubernetes và hướng dẫn riêng đặt trong `lab2/` theo phần việc thực tế.

## Bàn giao mỗi phần

Mỗi thành viên tạo nhánh riêng từ `main`, bổ sung hướng dẫn chạy, cấu hình mẫu, kết quả kiểm thử, ảnh/log và cách dọn tài nguyên. Phối hợp với Lên khi cần sửa mã hạ tầng Lab 1. Không ghi hoàn thành hoặc PASS khi chưa có lần chạy và bằng chứng thật.
