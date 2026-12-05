# Terraform Lab 1 - Giai đoạn VPC

Mốc hiện tại gồm 1 VPC, 1 subnet dự kiến public, 1 subnet private, 1 Internet Gateway và quản lý Default Security Group với danh sách ingress/egress trống. Chưa thêm route tables, NAT Gateway, Security Groups riêng và EC2.

Tên public/private mô tả vai trò dự kiến. Subnet public sẽ có đường ra Internet sau khi module route tạo route qua IGW và liên kết đúng subnet. Giai đoạn này dùng `plan` để xem trước; triển khai đầy đủ ở mốc tiếp theo.

## Yêu cầu

- Terraform từ 1.10 đến trước 2.0; phiên bản dùng cho kiểm tra tự động là 1.17.3.
- AWS provider được chọn và khóa bằng `.terraform.lock.hcl`.
- AWS CLI v2; lệnh `aws sts get-caller-identity --profile nt548` trả về IAM user làm lab.
- Region mặc định: `ap-southeast-1`.

## 1. Cấu hình profile cho Terraform trên PowerShell

Profile `nt548` đã được đăng nhập bằng `aws login`. Tạo profile `nt548-terraform` để Terraform nhận credentials qua AWS CLI; các câu lệnh sau chỉ sửa cấu hình AWS cục bộ.

```powershell
aws configure set region ap-southeast-1 --profile nt548
aws configure set credential_process "aws configure export-credentials --profile nt548 --format process" --profile nt548-terraform
aws configure set region ap-southeast-1 --profile nt548-terraform
aws sts get-caller-identity --profile nt548-terraform --no-cli-pager
```

ARN ở lệnh cuối phải trỏ đến IAM user của bạn. Nếu phiên hết hạn, chạy `aws login --profile nt548` và chọn lại đúng IAM user. Khi được hỏi cài AWS skills/MCP cho coding agent, có thể chọn `n`.

Theo [AWS, mục Sharing Login credentials as process credentials](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html), `credential_process` giúp công cụ/SDK dùng thông tin đăng nhập từ phiên `aws login`.

## 2. Tạo cấu hình cá nhân

Tại thư mục gốc repository, vào `terraform/`, rồi copy cấu hình mẫu nếu chưa có file cá nhân:

```powershell
Set-Location terraform
if (-not (Test-Path terraform.tfvars)) {
    Copy-Item terraform.tfvars.example terraform.tfvars
}
```

Mặc định dùng VPC `10.54.0.0/16`, subnet public `10.54.1.0/24`, subnet private `10.54.2.0/24`. Để giữ cách chia subnet nhất quán, mốc này nhận VPC IPv4 `/16`. Thay biến `vpc_cidr` nếu mạng mặc định trùng với mạng dự định sử dụng khác.

## 3. Khởi tạo và kiểm tra

Chạy từng lệnh, chỉ tiếp tục khi lệnh trước thành công:

```powershell
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan
```

- `init` tải provider theo lock file.
- `validate` kiểm tra cấu hình.
- `test` chạy 4 trường hợp bằng mock provider; không tạo tài nguyên AWS và không phải minh chứng triển khai AWS.
- `plan` đọc danh sách Availability Zone và lập kế hoạch. Nếu state mới, mốc VPC dự kiến **5 to add, 0 to change, 0 to destroy**.

Giai đoạn này chưa chạy `apply`. Kiểm thử SSH, NAT và Internet cần các module còn lại cùng tài nguyên được triển khai thật.

Workflow `.github/workflows/lab1-terraform-checks.yml` chạy fmt, init, validate và các test giả lập trên GitHub Actions. Đây là kiểm tra mã Lab 1; không có bước triển khai AWS và không cần AWS secrets. Pipeline triển khai/Checkov của Lab 2 sẽ thực hiện riêng.

Nếu `init` báo checksum provider khác nền tảng, không bỏ qua việc kiểm tra checksum. Gửi thông báo lỗi để bổ sung checksum đúng nền tảng vào lock file.

## Cấu trúc đang có

| File | Chức năng |
| --- | --- |
| `versions.tf` | Ràng buộc Terraform và AWS provider |
| `providers.tf` | Region, profile và tags chung |
| `variables.tf` | Biến và kiểm tra đầu vào |
| `main.tf` | Chọn Availability Zone và gọi module VPC |
| `outputs.tf` | Thông tin mạng và resource IDs |
| `modules/vpc/` | VPC, subnet, IGW và Default Security Group |
| `tests/vpc.tftest.hcl` | Kiểm thử cấu hình bằng provider giả lập |

## Tài liệu tham khảo

- [HashiCorp: Default Security Group](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/default_security_group): AWS tạo Default SG cùng VPC; Terraform quản lý SG đó, không tạo thêm một SG mặc định khác.
- [HashiCorp: provider mocking](https://developer.hashicorp.com/terraform/language/tests/mocking).
