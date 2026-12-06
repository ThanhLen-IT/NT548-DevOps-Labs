# NT548 – Thực hành DevOps trên AWS

Repository của **nhóm 2, lớp NT548.R11**. Mỗi bài lab có thư mục riêng để dễ chạy mã, lưu minh chứng và bàn giao.

## Thành viên và phân công

| Người | Thành viên | MSSV | Phần phụ trách |
| --- | --- | --- | --- |
| 1 | Khương Thành Lên | 24520949 | Lab 1: Terraform, CloudFormation, kiểm thử, minh chứng và báo cáo |
| 2 | Trần Anh Duy | 24520397 | Lab 2 Câu 1: GitHub Actions, Checkov; tổng hợp báo cáo Lab 2 |
| 3 | Cao Tài | 23521368 | Lab 2 Câu 2: CodeBuild, CodePipeline, cfn-lint, Taskcat |
| 4 | Phan Văn Duy | 24520396 | Lab 2 Câu 3: ứng dụng, Docker, Jenkins, Kubernetes, SonarQube |

## Cấu trúc repository

| Đường dẫn | Nội dung |
| --- | --- |
| [lab1/](lab1/README.md) | Hướng dẫn đầy đủ Lab 1 |
| [lab1/terraform/](lab1/terraform/README.md) | Terraform và 10 test mô phỏng |
| [lab1/cloudformation/](lab1/cloudformation/README.md) | Root template và năm nested template |
| [lab1/tests/](lab1/tests/README.md) | Tiêu chí kiểm thử AWS |
| [lab1/docs/](lab1/docs/README.md) | Trạng thái thực hiện và liên kết báo cáo |
| [lab1/evidence/](lab1/evidence/) | Log Terraform và minh chứng CloudFormation |
| [lab2/](lab2/README.md) | Phân công và nơi phát triển Lab 2 |
| [.github/workflows/](.github/workflows/) | Workflow GitHub Actions dùng cho các lab |

Workflow phải ở `.github/workflows/` tại gốc repo để GitHub nhận diện. Các file cấu hình Git và `AGENTS.md` cũng được giữ ở gốc.

## Lấy mã

```powershell
git clone https://github.com/ThanhLen-IT/NT548-DevOps-Labs.git
Set-Location NT548-DevOps-Labs
git switch main
git pull --ff-only origin main
```

Nếu đã clone, mở đúng thư mục repo rồi bỏ hai lệnh đầu. Mỗi thành viên tạo nhánh riêng từ `main` để làm phần được giao, sau đó mở pull request về `main`.

## Chạy Lab 1

Đọc [hướng dẫn Lab 1](lab1/README.md) để cài công cụ, xác thực AWS, cấu hình đầu vào, triển khai, SSH, lưu log và dọn tài nguyên.

Kiểm tra Terraform không tạo tài nguyên AWS, chạy từ gốc repo:

```powershell
Set-Location .\lab1\terraform
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
```

CloudFormation chạy theo [hướng dẫn riêng](lab1/cloudformation/README.md); các lệnh đóng gói và triển khai được thực hiện từ thư mục `lab1/`.

Lab 1 đã triển khai và kiểm thử SSH/NAT trên AWS, sau đó đã dọn cả hai bộ hạ tầng. IP/ID trong minh chứng là kết quả lịch sử; lần chạy mới phải lấy Outputs mới. CI chỉ kiểm tra cấu hình/mô phỏng và cfn-lint, không tạo hạ tầng AWS.

## Nếu đã dùng cấu trúc cũ

Mã trước đây ở `terraform/` và `cloudformation/` đã chuyển vào `lab1/`. Tài liệu, bộ test và minh chứng tương ứng nằm trong `lab1/docs/`, `lab1/tests/` và `lab1/evidence/`.

Các file cục bộ không được Git quản lý như `terraform.tfvars`, state, plan và cache có thể vẫn nằm trong thư mục cũ sau khi pull. Giữ bản cũ, sao chép cấu hình cần dùng sang `lab1/terraform/` rồi chạy lại `terraform init`. Nếu còn hạ tầng đang được quản lý, phải xác định đúng state trước khi chạy Terraform; không xóa state để thay cho destroy.

Không commit PEM, credentials, state, plan hoặc cấu hình bí mật. Giữ private key ngoài repo.
