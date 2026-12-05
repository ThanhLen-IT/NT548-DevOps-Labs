# Hướng dẫn làm việc

## Bối cảnh
- NT548, Lab 1 và Lab 2; giải thích và viết tài liệu bằng tiếng Việt.
- Người 1: toàn bộ hạ tầng, kiểm thử và báo cáo Lab 1.
- Người 2: Lab 2 Câu 1, GitHub Actions/Checkov và tổng hợp báo cáo Lab 2.
- Người 3: Lab 2 Câu 2, CodeBuild/CodePipeline/cfn-lint/Taskcat.
- Người 4: Lab 2 Câu 3, ứng dụng/Docker/Jenkins/Kubernetes/SonarQube.

## Cấu trúc và phối hợp
- `terraform/`: mã hạ tầng Terraform dùng chung cho hai lab.
- `cloudformation/`: mã CloudFormation dùng chung cho hai lab.
- `tests/lab1/`, `docs/lab1/`, `evidence/lab1/`: kiểm thử, tài liệu và minh chứng.
- `terraform/tests/`: test Terraform với provider giả lập, không tạo tài nguyên AWS.
- Giữ phong cách hiện có; phối hợp với Người 1 khi thay đổi mã hạ tầng.
- Giữ trạng thái triển khai và công cụ cần chạy trong `docs/lab1/README.md`.

## Kiểm tra
- Chạy `terraform fmt -check -recursive`, `terraform validate` và `terraform test` trong `terraform/` sau khi sửa Terraform.
- Các test của giai đoạn VPC dùng mock provider. Test mới tạo tài nguyên thật phải được ghi rõ và tách khỏi bộ test offline.
- Phân biệt kiểm tra tĩnh/mô phỏng với kết quả đã chạy trên AWS.
- Khi chưa có tài nguyên hoặc ảnh/log thật, ghi chưa chạy; không tự tạo minh chứng PASS.

## Cấu hình cục bộ
- Giữ `.terraform.lock.hcl` trong Git; không commit state, plan, credentials hoặc khóa SSH.
- Dùng cấu hình mẫu và biến; phiên đăng nhập AWS nằm ngoài repository.
- Trước khi apply/destroy, xác định đúng account, region, profile và state. Thực hiện trong phạm vi người dùng yêu cầu.
