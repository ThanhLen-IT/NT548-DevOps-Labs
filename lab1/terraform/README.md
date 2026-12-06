# Terraform Lab 1 - Hạ tầng đầy đủ

Mã Terraform gồm 5 module: VPC, NAT Gateway, route tables, Security Groups và EC2. Hạ tầng có 1 VPC, 2 subnet trong cùng AZ, IGW, NAT/EIP, 2 route table, 2 EC2 Ubuntu Server 24.04 và Security Groups riêng.

Lab 1 đã được triển khai và kiểm thử trên AWS: 10 test mô phỏng đạt, SSH public/private và Internet qua NAT thành công; 21 tài nguyên Terraform đã được xóa sau thực hành. Các lần chạy lại cần kiểm thử bằng ID/IP mới.

## Chuẩn bị

- Terraform từ 1.10 đến trước 2.0; CI dùng Terraform 1.17.3.
- AWS provider được khóa trong `.terraform.lock.hcl`.
- AWS CLI v2 đã đăng nhập đúng IAM user qua profile `nt548`.
- Key pair `nt548-lab1-key` đã tạo ở `ap-southeast-1`; file PEM giữ trên máy cá nhân ngoài repo.
- Quyền EC2/VPC và đọc SSM Parameter Store để lấy AMI Ubuntu theo region.

Nếu cần cấu hình profile dùng với Terraform, tại PowerShell chạy:

```powershell
aws configure set credential_process "aws configure export-credentials --profile nt548 --format process" --profile nt548-terraform
aws configure set region ap-southeast-1 --profile nt548-terraform
aws sts get-caller-identity --profile nt548-terraform --no-cli-pager
```

Khi phiên hết hạn, chạy `aws login --profile nt548` và chọn đúng IAM user. Cách chia sẻ credentials này được mô tả trong [tài liệu AWS](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html#cli-configure-sign-in-process).

## 1. Cấu hình IPv4 SSH

Từ gốc repo, vào `lab1/terraform/` bằng `Set-Location .\lab1\terraform`, rồi chạy các lệnh bên dưới trong thư mục này. Giữ file `terraform.tfvars` đã có; nếu chưa có thì copy cấu hình mẫu:

```powershell
if (-not (Test-Path terraform.tfvars)) {
    Copy-Item terraform.tfvars.example terraform.tfvars
}
```

Cập nhật IP hiện tại, giữ các thiết lập khác trong file:

```powershell
$labPublicIp = [System.Net.IPAddress]::Parse((Invoke-RestMethod "https://checkip.amazonaws.com").Trim())
if ($labPublicIp.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) {
    throw "Can dia chi IPv4 public de cau hinh SSH."
}
$labSshSetting = 'allowed_ssh_cidr = "' + $labPublicIp.IPAddressToString + '/32"'
$labConfig = Get-Content terraform.tfvars -Raw
if ($labConfig -match '(?m)^[ \t]*allowed_ssh_cidr[ \t]*=') {
    $labConfig = $labConfig -replace '(?m)^[ \t]*allowed_ssh_cidr[ \t]*=[^\r\n]*', $labSshSetting
} else {
    $labConfig += "`n$labSshSetting`n"
}
Set-Content terraform.tfvars -Value $labConfig -Encoding utf8
```

Kiểm tra `terraform.tfvars`: `allowed_ssh_cidr` phải là IP hiện tại `/32`; `key_name` mặc định là tên key pair trên AWS, không phải đường dẫn file PEM. Mỗi lần đổi mạng/IP, cập nhật CIDR rồi plan/apply lại để cập nhật rule SSH.

Mặc định: region `ap-southeast-1`, VPC `10.54.0.0/16`, public subnet `10.54.1.0/24`, private subnet `10.54.2.0/24`, instance type `t3.micro` và hai root volume gp3 10 GiB có mã hóa.

## 2. Kiểm tra trước khi triển khai

Sau khi đăng nhập AWS, bật log trước khi chạy kiểm tra:

```powershell
New-Item -ItemType Directory -Path "..\evidence" -Force | Out-Null
Start-Transcript -Path "..\evidence\terraform-run.log" -Append
```

Chạy lần lượt, chỉ tiếp tục khi lệnh trước thành công:

```powershell
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan
```

- `terraform test` chạy 10 test với mock provider, không tạo tài nguyên AWS.
- `terraform plan` đọc AZ, AMI từ SSM và key pair thực trong region. Nếu key pair không tồn tại trong đúng region hoặc thiếu quyền đọc SSM, sửa lỗi trước khi tiếp tục.
- Với state mới, kế hoạch đầy đủ dự kiến **21 to add, 0 to change, 0 to destroy**. Số này gồm 5 tài nguyên quản lý VPC, 2 NAT/EIP, 6 route/association, 6 SG/rule và 2 EC2.
- Workflow `Lab 1 Terraform checks` chỉ chạy fmt/init/validate/test mô phỏng. Pipeline Checkov/triển khai của Lab 2 làm riêng.

## 3. Triển khai sau khi đã xem plan

```powershell
terraform plan "-out=lab1.tfplan"
terraform apply "lab1.tfplan"
terraform output
```

Đây là bước tạo tài nguyên AWS thật; EC2, EBS, NAT Gateway và địa chỉ IPv4 public có thể phát sinh phí theo tài khoản và thời gian sử dụng. Khi không cần giữ hạ tầng, dùng quy trình dọn bên dưới.

Default SG của VPC được quản lý với ingress/egress trống. Hai EC2 dùng SG riêng; public chỉ nhận TCP/22 từ IPv4 `/32` đã cấu hình, private chỉ nhận TCP/22 từ public SG. Egress của hai SG cho phép lưu lượng đi ra; private subnet có default route qua NAT, public subnet có default route qua IGW.

AMI được lấy từ [SSM public parameter của Canonical](https://ubuntu.com/aws/docs/aws-how-to/instances/find-ubuntu-images/), theo Ubuntu Server 24.04 AMD64. Các instance yêu cầu IMDSv2 và mã hóa root EBS.

## 4. Chờ EC2 sẵn sàng

```powershell
$labDeployment = terraform output -json deployment | ConvertFrom-Json
aws ec2 wait instance-status-ok --instance-ids $labDeployment.public_instance_id $labDeployment.private_instance_id --region $labDeployment.region --profile nt548-terraform
```

Lệnh wait có thể không in nội dung khi thành công. Kiểm tra `$LASTEXITCODE -eq 0` trước khi tiếp tục.

## 5. SSH từ Windows qua cùng một private key

Chỉ rõ đường dẫn PEM thực tế trên máy; ví dụ cấu trúc thư mục người thực hiện hiện tại dùng file ở `D:\Workspaces\Nt548-DevOps\Labs\NT548-DevOps-Labs\AWS-Key\nt548-lab1-key.pem` khi đứng trong `lab1/terraform/`. Điều chỉnh đường dẫn nếu lưu ở vị trí khác.

```powershell
$labKeyPath = (Resolve-Path "D:\Workspaces\Nt548-DevOps\Labs\NT548-DevOps-Labs\AWS-Key\nt548-lab1-key.pem").Path
$labSshPrincipal = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
icacls.exe $labKeyPath /inheritance:r
icacls.exe $labKeyPath /grant:r "${labSshPrincipal}:R"
```

Tạo SSH config cục bộ để ProxyJump dùng đúng key cho cả public và private:

```powershell
$labDeployment = terraform output -json deployment | ConvertFrom-Json
$labSshDirectory = Join-Path $env:USERPROFILE ".ssh"
New-Item -ItemType Directory -Path $labSshDirectory -Force | Out-Null
$labSshConfig = Join-Path $labSshDirectory "nt548-lab1-tf.config"
$labKeyForSsh = $labKeyPath.Replace('\', '/')
@"
Host nt548-public
    HostName $($labDeployment.public_instance_ip)
    User ubuntu
    IdentityFile "$labKeyForSsh"
    IdentitiesOnly yes

Host nt548-private
    HostName $($labDeployment.private_instance_ip)
    User ubuntu
    IdentityFile "$labKeyForSsh"
    IdentitiesOnly yes
    ProxyJump nt548-public
"@ | Set-Content -Path $labSshConfig -Encoding ascii
```

Kết nối, chấp nhận host key khi đã đối chiếu đúng máy:

```powershell
ssh -F "$labSshConfig" nt548-public
```

Gõ `exit` để trở lại PowerShell, rồi kiểm tra private:

```powershell
ssh -F "$labSshConfig" nt548-private
```

Private key giữ trên Windows, không cần chép lên Public EC2.

## 6. Kiểm tra Internet qua NAT và lưu minh chứng

Sau khi trở lại PowerShell, chạy:

```powershell
ssh -F "$labSshConfig" nt548-public "hostname; curl -4 -fsS --connect-timeout 10 --max-time 20 https://checkip.amazonaws.com"
ssh -F "$labSshConfig" nt548-private "hostname; curl -4 -fsS --connect-timeout 10 --max-time 20 https://checkip.amazonaws.com"
terraform output -raw nat_public_ip
```

Địa chỉ public mà lệnh curl trên private trả về phải trùng `nat_public_ip`. Đây là minh chứng private đi ra Internet qua NAT. Ghi riêng bằng chứng tài nguyên, route, SG, SSH và kết quả NAT theo [bảng test](../tests/README.md).

## 7. Dọn tài nguyên

Dùng đúng thư mục state và cấu hình đã triển khai:

```powershell
terraform plan -destroy "-out=lab1-destroy.tfplan"
terraform apply "lab1-destroy.tfplan"
terraform state list
Stop-Transcript
```

Xem danh sách trước khi xác nhận. Việc destroy hạ tầng Terraform không xóa key pair có sẵn vì key pair chỉ được đọc bằng data source. Giữ file state để quản lý đúng các lần cập nhật, nhưng không commit state hoặc plan vào Git.

## Phân công module

| Module | Nội dung |
| --- | --- |
| `vpc` | VPC, subnet, IGW và Default SG |
| `nat-gateway` | EIP và NAT ở subnet public |
| `route-tables` | Public route qua IGW, private route qua NAT và liên kết subnet |
| `security-groups` | SG riêng, SSH theo nguồn và các rule egress |
| `ec2` | Public/Private EC2, key pair, IMDSv2 và EBS mã hóa |
