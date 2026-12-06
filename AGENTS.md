# Hướng dẫn làm việc

## Bối cảnh
- NT548, Lab 1 và Lab 2; giải thích và viết tài liệu bằng tiếng Việt.
- Người 1: toàn bộ hạ tầng, kiểm thử và báo cáo Lab 1.
- Người 2: Lab 2 Câu 1, GitHub Actions/Checkov và tổng hợp báo cáo Lab 2.
- Người 3: Lab 2 Câu 2, CodeBuild/CodePipeline/cfn-lint/Taskcat.
- Người 4: Lab 2 Câu 3, ứng dụng/Docker/Jenkins/Kubernetes/SonarQube.

## Cấu trúc và phối hợp
- `lab1/terraform/`: mã hạ tầng Terraform của Lab 1; Lab 2 có thể tham chiếu từ pipeline.
- `lab1/cloudformation/`: mã CloudFormation của Lab 1; Lab 2 có thể tham chiếu từ pipeline.
- `lab1/tests/`, `lab1/docs/`, `lab1/evidence/`: kiểm thử, tài liệu và minh chứng Lab 1.
- `lab2/`: mã và hướng dẫn riêng của Lab 2; workflow GitHub Actions phải nằm tại `.github/workflows/` ở gốc repo.
- `lab1/terraform/tests/`: test Terraform với provider giả lập, không tạo tài nguyên AWS.
- Giữ phong cách hiện có; phối hợp với Người 1 khi thay đổi mã hạ tầng.
- Giữ trạng thái triển khai và công cụ cần chạy trong `lab1/docs/README.md`.

## Kiểm tra
- Chạy `terraform fmt -check -recursive`, `terraform validate` và `terraform test` trong `lab1/terraform/` sau khi sửa Terraform.
- Các test của giai đoạn VPC dùng mock provider. Test mới tạo tài nguyên thật phải được ghi rõ và tách khỏi bộ test offline.
- Phân biệt kiểm tra tĩnh/mô phỏng với kết quả đã chạy trên AWS.
- Tài liệu kết quả chỉ liệt kê những việc đã thực hiện và có ảnh/log xác nhận; bỏ các testcase dự kiến hoặc chưa thực hiện, không tự tạo minh chứng PASS.

## Cấu hình cục bộ
- Giữ `.terraform.lock.hcl` trong Git; không commit state, plan, credentials hoặc khóa SSH.
- Dùng cấu hình mẫu và biến; phiên đăng nhập AWS nằm ngoài repository.
- Trước khi apply/destroy, xác định đúng account, region, profile và state. Thực hiện trong phạm vi người dùng yêu cầu.
