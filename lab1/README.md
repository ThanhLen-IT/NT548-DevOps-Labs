# Lab 1 – Terraform và CloudFormation trên AWS

Lab 1 của nhóm 2, lớp **NT548.R11**. Toàn bộ mã và minh chứng của bài này nằm trong thư mục `lab1/`. Lab 1 triển khai cùng mô hình bằng Terraform và CloudFormation, kiểm thử trên AWS và dọn tài nguyên sau thực hành.

## 1. Thành viên và phân công

| Người | Thành viên | MSSV | Phần phụ trách |
| --- | --- | --- | --- |
| 1 | Khương Thành Lên | 24520949 | Toàn bộ Lab 1: Terraform, CloudFormation, kiểm thử, minh chứng và báo cáo |
| 2 | Trần Anh Duy | 24520397 | Lab 2 Câu 1: GitHub Actions, Checkov; tổng hợp báo cáo Lab 2 |
| 3 | Cao Tài | 23521368 | Lab 2 Câu 2: CodeBuild, CodePipeline, cfn-lint, Taskcat |
| 4 | Phan Văn Duy | 24520396 | Lab 2 Câu 3: ứng dụng, Docker, Jenkins, Kubernetes, SonarQube |

Lab 1 đã triển khai, kiểm thử SSH/NAT và dọn cả hai bộ hạ tầng. Nội dung Lab 2 được phát triển riêng; không coi workflow kiểm tra tĩnh Lab 1 là pipeline triển khai hoàn chỉnh Lab 2.

## 2. Mô hình và mã nguồn

| Đường dẫn | Chức năng |
| --- | --- |
| `terraform/` | Câu 1; main.tf gọi năm module, đầu vào trong variables.tf, đầu ra trong outputs.tf |
| `terraform/modules/` | VPC, NAT Gateway, route tables, Security Groups và EC2 |
| `terraform/tests/` | 10 test mô phỏng bằng mock provider, không tạo tài nguyên AWS |
| `cloudformation/main.yaml` | Câu 2; root stack gọi năm nested stack |
| `cloudformation/modules/` | Năm template thành phần tương ứng các module Terraform |
| `cloudformation/iam-artifacts-policy.example.json` | Policy S3 mẫu, giới hạn quyền vào bucket chứa template của lab |
| `tests/` | Nội dung kiểm thử AWS thực tế |
| `docs/README.md` | Trạng thái triển khai và các kết quả đã xác nhận |
| `evidence/` | Ảnh và log thực tế; CloudFormation có thư mục con riêng |

Mặc định: VPC `10.54.0.0/16`, public subnet `10.54.1.0/24`, private subnet `10.54.2.0/24`, hai EC2 Ubuntu 24.04 AMD64 loại `t3.micro`, NAT/EIP ở public subnet. Public route đi qua IGW; private route qua NAT. Public EC2 chỉ nhận SSH từ IPv4 `/32`; private EC2 chỉ nhận SSH từ Public SG. Private EC2 không có public IP; truy cập bằng ProxyJump. Root EBS mã hóa và IMDSv2 bắt buộc.

**Default SG khác nhau:** Terraform quản lý default SG với ingress/egress trống. CloudFormation để AWS tự tạo default SG và giữ rule mặc định; cả hai EC2 CloudFormation dùng SG riêng. Xem rule thực tế khi viết báo cáo Câu 2.

## 3. Chuẩn bị trên Windows PowerShell

Công cụ: Git, Terraform 1.17.3 (CI đã kiểm tra), AWS CLI v2 có `aws login` (từ 2.32.0), OpenSSH client. VS Code chỉ là trình chỉnh sửa, không thay thế các công cụ dòng lệnh.

```powershell
git --version
terraform version
aws --version
ssh -V
```

Nếu vừa cài công cụ nhưng terminal chưa nhận PATH, mở lại PowerShell/VS Code hoặc nạp PATH:

```powershell
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
```

Lấy mã và chuyển đúng nhánh hiện có:

```powershell
git clone https://github.com/ThanhLen-IT/NT548-DevOps-Labs.git
Set-Location NT548-DevOps-Labs
git fetch origin
git switch main
git pull --ff-only origin main
$repoRoot = (Get-Location).Path
$labRoot = Join-Path $repoRoot "lab1"
```

Nếu đã clone, bỏ lệnh clone và mở đúng thư mục repo. Không clone lồng thêm một bản vào repo cũ. `$repoRoot` là gốc repository, còn `$labRoot` là thư mục `lab1/`. Các đường dẫn trong bảng cấu trúc và các liên kết bên dưới tính từ `lab1/`.

Nếu đã dùng cấu trúc cũ có `terraform/` tại gốc repo, các file cục bộ bị Git bỏ qua như `terraform.tfvars`, state và plan sẽ không tự chuyển khi pull. Giữ bản cũ và sao chép cấu hình cần dùng sang `lab1/terraform/`; chạy lại `terraform init` tại đó. Nếu còn hạ tầng đang được quản lý, phải xác định đúng state trước khi chạy Terraform. Lần Lab 1 đã báo cáo của nhóm đã destroy xong và state trống.

## 4. Tài khoản, profile và key pair

Hướng dẫn sử dụng account thực hành `978573505812`, IAM user `nt548-lab1`, region Singapore `ap-southeast-1`. Khi dùng tài khoản khác, sửa account ID trong policy S3 và tên bucket cho phù hợp. Không dùng root cho lệnh triển khai hằng ngày.

IAM user cần quyền EC2/VPC, CloudFormation, đọc SSM và `SignInLocalDevelopmentAccess`. Câu 2 cần thêm policy S3 mẫu trong `cloudformation/`, thay `ACCOUNT_ID` bằng account thực tế rồi nhờ tài khoản có quyền quản trị IAM gắn vào user. Không cấp thêm IAM FullAccess chỉ để chạy bài lab.

```powershell
aws login --profile nt548
aws configure set credential_process "aws configure export-credentials --profile nt548 --format process" --profile nt548-terraform
aws configure set region ap-southeast-1 --profile nt548-terraform
aws sts get-caller-identity --profile nt548-terraform --no-cli-pager
```

Đối chiếu Account và ARN phải đúng IAM user. Phiên đăng nhập có thời hạn; khi hết hạn chạy lại `aws login --profile nt548`. Không chạy `export-credentials` trực tiếp để chụp kết quả vì lệnh này xuất credentials.

Tạo key pair RSA tên `nt548-lab1-key` ở Singapore nếu chưa có, tải PEM một lần và giữ ngoài repo. Ví dụ vị trí hiện tại:

```text
D:\Workspaces\Nt548-DevOps\Labs\NT548-DevOps-Labs\AWS-Key\nt548-lab1-key.pem
```

Kiểm tra key trên AWS, rồi khai báo đường dẫn PEM thật trên máy:

```powershell
aws ec2 describe-key-pairs --key-names nt548-lab1-key --region ap-southeast-1 --profile nt548-terraform --no-cli-pager
$labKeyPath = "D:\Workspaces\Nt548-DevOps\Labs\NT548-DevOps-Labs\AWS-Key\nt548-lab1-key.pem"
$labKeyPath = (Resolve-Path $labKeyPath).Path
$labKeyOwner = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
icacls.exe $labKeyPath /inheritance:r
icacls.exe $labKeyPath /grant:r "${labKeyOwner}:(R)"
```

Nếu PEM có trên máy nhưng key pair không có ở region, kiểm tra lại account/region trước. Không tạo key trùng tên và ghi đè PEM cũ. `key_name`/`KeyName` là tên trên AWS, không phải đường dẫn PEM.

## 5. Câu 1 – Terraform

### 5.1. Đầu vào và kiểm tra

```powershell
Set-Location "$labRoot\terraform"
if (-not (Test-Path terraform.tfvars)) { Copy-Item terraform.tfvars.example terraform.tfvars }
notepad terraform.tfvars
```

Điền theo mẫu sau, thay IP bằng kết quả thật của máy đang chạy:

```hcl
aws_region       = "ap-southeast-1"
aws_profile      = "nt548-terraform"
project_name     = "nt548-lab1-tf"
vpc_cidr         = "10.54.0.0/16"
allowed_ssh_cidr = "YOUR_PUBLIC_IPV4/32"
key_name         = "nt548-lab1-key"
instance_type    = "t3.micro"
```

Lấy IP: `(Invoke-RestMethod "https://checkip.amazonaws.com").Trim()`. Không nhập nguyên `YOUR_PUBLIC_IPV4`; không dùng `0.0.0.0/0`. Giữ mạng đang dùng trong lúc triển khai và kiểm thử.

Sau khi đăng nhập AWS, bật transcript để lưu log từ đầu:

```powershell
New-Item -ItemType Directory -Path "$labRoot\evidence" -Force | Out-Null
Start-Transcript -Path "$labRoot\evidence\terraform-run.log" -Append
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan "-out=lab1.tfplan"
```

Chạy lần lượt và dừng khi có lỗi. `fmt -check` có thể không in gì khi đạt; `validate` cần xác nhận hợp lệ; test mock hiện có 10 run. Với state mới, plan dự kiến 21 thêm/0 sửa/0 xóa. State đã có tài nguyên có thể cho kết quả khác; đọc plan thực tế trước khi apply.

### 5.2. Tạo hạ tầng

Lệnh apply sau tạo tài nguyên AWS thật; EC2, EBS, NAT Gateway và IPv4 public có thể phát sinh phí trong thời gian giữ tài nguyên.

```powershell
terraform apply "lab1.tfplan"
terraform output deployment
$labDeployment = terraform output -json deployment | ConvertFrom-Json
aws ec2 wait instance-status-ok --instance-ids $labDeployment.public_instance_id $labDeployment.private_instance_id --region $labDeployment.region --profile nt548-terraform
```

Chỉ tiếp tục khi apply và wait thành công. Wait có thể không in kết quả; kiểm tra `$LASTEXITCODE` ngay sau lệnh AWS, giá trị 0 là thành công.

### 5.3. SSH và kiểm thử

Dùng `$labKeyPath` đã khai báo ở bước 4. Tạo config riêng để cả hai bước SSH dùng đúng key:

```powershell
$labSshDir = Join-Path $env:USERPROFILE ".ssh"
New-Item -ItemType Directory -Path $labSshDir -Force | Out-Null
$labSshConfig = Join-Path $labSshDir "nt548-lab1-tf.config"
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

ssh -F "$labSshConfig" -o ConnectTimeout=10 nt548-public
```

Trong Ubuntu public chạy `hostname` và `ip -4 -br addr`; đối chiếu với EC2 Console. Lần kết nối đầu tiên, đối chiếu host/fingerprint trước khi chấp nhận. Gõ `exit` về PowerShell, rồi:

```powershell
ssh -F "$labSshConfig" -o ConnectTimeout=10 nt548-private
```

Trong Ubuntu private:

```bash
hostname
ip -4 -br addr
curl -4 -fsS --connect-timeout 10 --max-time 20 https://checkip.amazonaws.com
exit
```

Về PowerShell, đối chiếu NAT EIP:

```powershell
terraform output -raw nat_public_ip
```

IP curl phải trùng NAT EIP. Chụp câu lệnh, hostname/IP và kết quả để làm minh chứng. Private key luôn nằm trên Windows; không copy PEM lên public EC2.

### 5.4. IP thay đổi và dọn tài nguyên

Khi IP Wi-Fi/4G thay đổi, sửa `allowed_ssh_cidr` trong terraform.tfvars rồi:

```powershell
terraform plan "-out=lab1-ssh-update.tfplan"
terraform apply "lab1-ssh-update.tfplan"
```

Chỉ áp dụng khi plan đúng thay đổi rule SSH dự kiến. Đổi IP trên máy không tự cập nhật rule AWS.

Sau khi lưu đủ ảnh/log, dọn bằng đúng thư mục state đã triển khai:

```powershell
terraform plan -destroy "-out=lab1-destroy.tfplan"
terraform apply "lab1-destroy.tfplan"
terraform state list
Stop-Transcript
```

Kiểm tra plan trước khi thực thi. Với bản chạy đã xác nhận, 21 tài nguyên đã được xóa và state list trống. Key có sẵn không bị xóa vì chỉ được đọc bằng data source. Không xóa file state thủ công để thay cho destroy; không commit state hoặc tfplan.

## 6. Câu 2 – CloudFormation

Chạy tại thư mục `lab1/`; chỉ dùng Outputs của Câu 2, không dùng IP Terraform cũ.

### 6.1. Chuẩn bị bucket S3

```powershell
Set-Location $labRoot
$cfRegion = "ap-southeast-1"
$cfProfile = "nt548-terraform"
$cfStackName = "nt548-lab1-cf"
$cfAccount = (aws sts get-caller-identity --profile $cfProfile --query Account --output text --no-cli-pager).Trim()
if ($LASTEXITCODE -ne 0 -or $cfAccount -ne "978573505812") { throw "Kiem tra lai tai khoan AWS." }
$cfBucket = "nt548-lab1-artifacts-$cfAccount-$cfRegion"
New-Item -ItemType Directory -Path "$labRoot\evidence\cloudformation" -Force | Out-Null
Start-Transcript -Path "$labRoot\evidence\cloudformation\cloudformation-run.log" -Append
```

Bucket chỉ tạo một lần. Nếu đã có bucket của chính lab thì dùng lại; nếu bị trùng tên thuộc tài khoản khác, dừng và đổi tên cùng policy S3.

```powershell
aws s3api create-bucket --bucket $cfBucket --region $cfRegion --create-bucket-configuration LocationConstraint=$cfRegion --profile $cfProfile --no-cli-pager
aws s3api put-public-access-block --bucket $cfBucket --public-access-block-configuration "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true" --region $cfRegion --profile $cfProfile --no-cli-pager
```

Dừng ngay khi lệnh lỗi. Bucket không cần mở public; template được đọc bằng quyền AWS. Policy mẫu S3 giới hạn object trong prefix `lab1/`, vì vậy lệnh package phải dùng đúng prefix này.

### 6.2. Validate và package

```powershell
$cfTemplates = @(Get-Item ".\cloudformation\main.yaml") + @(Get-ChildItem ".\cloudformation\modules\*.yaml")
foreach ($cfTemplate in $cfTemplates) {
    aws cloudformation validate-template --template-body "file://$($cfTemplate.FullName)" --region $cfRegion --profile $cfProfile --query Description --output text --no-cli-pager
    if ($LASTEXITCODE -ne 0) { throw "Template khong hop le: $($cfTemplate.Name)" }
    Write-Host "VALID: $($cfTemplate.Name)"
}
aws cloudformation package --template-file .\cloudformation\main.yaml --s3-bucket $cfBucket --s3-prefix lab1 --output-template-file .\cloudformation\packaged.yaml --region $cfRegion --profile $cfProfile
```

Cần đủ sáu template hợp lệ và thông báo package thành công. File packaged chỉ là kết quả sinh ra có URL S3; sửa template nguồn rồi package lại khi thay đổi mã. Không sửa tay packaged.yaml hoặc commit file này.

### 6.3. Deploy và đọc Outputs

```powershell
$cfIpText = (Invoke-RestMethod "https://checkip.amazonaws.com").Trim()
$cfIp = [System.Net.IPAddress]::Parse($cfIpText)
if ($cfIp.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { throw "Can IPv4 public." }
$cfSshCidr = "$cfIpText/32"
aws cloudformation deploy --template-file .\cloudformation\packaged.yaml --stack-name $cfStackName --parameter-overrides ProjectName=nt548-lab1-cf VpcCidr=10.54.0.0/16 AllowedSshCidr=$cfSshCidr KeyName=nt548-lab1-key InstanceType=t3.micro --tags Course=NT548 Lab=Lab1 ManagedBy=CloudFormation Project=nt548-lab1-cf --region $cfRegion --profile $cfProfile --no-cli-pager
```

Lệnh tạo tài nguyên AWS thật. Chờ root và năm nested stack CREATE_COMPLETE. Không chạy deploy lặp trong lúc stack đang tạo. Không cần CAPABILITY_IAM vì template hiện không tạo IAM/Lambda.

```powershell
aws cloudformation describe-stacks --stack-name $cfStackName --region $cfRegion --profile $cfProfile --query "Stacks[0].{Status:StackStatus,Outputs:Outputs}" --output json --no-cli-pager
$cfOutputRows = aws cloudformation describe-stacks --stack-name $cfStackName --region $cfRegion --profile $cfProfile --query "Stacks[0].Outputs" --output json --no-cli-pager | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw "Khong doc duoc Outputs." }
$cfOutputs = @{}
foreach ($cfOutput in $cfOutputRows) { $cfOutputs[$cfOutput.OutputKey] = $cfOutput.OutputValue }
aws ec2 wait instance-status-ok --instance-ids $cfOutputs.PublicInstanceId $cfOutputs.PrivateInstanceId --region $cfRegion --profile $cfProfile
```

Wait phải có exit code 0. Lưu ảnh root stack, Resources và Outputs trước khi dọn.

### 6.4. SSH public/private và NAT

```powershell
$cfSshDir = Join-Path $env:USERPROFILE ".ssh"
New-Item -ItemType Directory -Path $cfSshDir -Force | Out-Null
$cfSshConfig = Join-Path $cfSshDir "nt548-lab1-cf.config"
$cfKeyForSsh = $labKeyPath.Replace('\', '/')
@"
Host nt548-cf-public
    HostName $($cfOutputs.PublicInstanceIp)
    User ubuntu
    IdentityFile "$cfKeyForSsh"
    IdentitiesOnly yes

Host nt548-cf-private
    HostName $($cfOutputs.PrivateInstanceIp)
    User ubuntu
    IdentityFile "$cfKeyForSsh"
    IdentitiesOnly yes
    ProxyJump nt548-cf-public
"@ | Set-Content -Path $cfSshConfig -Encoding ascii

ssh -F "$cfSshConfig" -o ConnectTimeout=10 nt548-cf-public
```

Trong public chạy `hostname`, `ip -4 -br addr`, rồi `exit`. Sau đó:

```powershell
ssh -F "$cfSshConfig" -o ConnectTimeout=10 nt548-cf-private
```

Trong private chạy:

```bash
hostname
ip -4 -br addr
curl -4 -fsS --connect-timeout 10 --max-time 20 https://checkip.amazonaws.com
exit
```

Về PowerShell:

```powershell
$cfOutputs.NatPublicIp
```

Hai IP phải trùng nhau. Có thể đọc trực tiếp Outputs để đối chiếu độc lập:

```powershell
aws cloudformation describe-stacks --stack-name $cfStackName --region $cfRegion --profile $cfProfile --query "Stacks[0].Outputs[?OutputKey=='NatPublicIp'].OutputValue" --output text --no-cli-pager
```

Khi IP nguồn đổi, tính lại `$cfSshCidr`, chạy lại lệnh deploy với cùng tên stack/template và thông số còn lại. Kiểm tra nguồn /32 trên Public SG sau update. Nếu đã sửa template module, package lại trước khi deploy.

### 6.5. Dọn root stack rồi bucket

Sau khi đã lưu đủ ảnh và Outputs, xóa root stack để tự dọn các nested stack:

```powershell
aws cloudformation delete-stack --stack-name $cfStackName --region $cfRegion --profile $cfProfile --no-cli-pager
aws cloudformation wait stack-delete-complete --stack-name $cfStackName --region $cfRegion --profile $cfProfile
if ($LASTEXITCODE -ne 0) { throw "Chua xac nhan xoa stack thanh cong; xem Events." }
```

Trong CloudFormation Console, lọc **Deleted**, bật **View nested** và chụp root cùng năm nested stack DELETE_COMPLETE. Bucket tạo riêng nên dọn riêng khi không còn dùng cho Lab 2:

```powershell
aws s3 rm "s3://$cfBucket/lab1/" --recursive --region $cfRegion --profile $cfProfile
if ($LASTEXITCODE -ne 0) { throw "Chua xoa duoc template S3." }
aws s3 rb "s3://$cfBucket" --region $cfRegion --profile $cfProfile
Stop-Transcript
```

Lệnh rb không có --force, sẽ không xóa bucket còn object khác. Chụp dòng remove_bucket thành công. Key pair/PEM vẫn được giữ để tái sử dụng.

## 7. Minh chứng và tiêu chí kiểm thử

| Nội dung | Điều kiện đạt |
| --- | --- |
| VPC/subnet | Đúng CIDR, AZ; tách public/private |
| IGW/route | Public mặc định qua IGW; private qua NAT; đúng subnet associations |
| NAT | Available trong public subnet, có EIP |
| SG | Public SSH từ IP /32, private SSH từ Public SG; default SG đúng thiết kế của từng công cụ |
| EC2 | Running, status checks đạt; private không có public IP |
| SSH public | Đăng nhập được và hostname/IP khớp AWS |
| SSH private | Đăng nhập qua ProxyJump, hostname/IP đúng máy private |
| Internet qua NAT | Curl private trả về IP trùng EIP của NAT |
| Dọn | Terraform hết tài nguyên managed; CloudFormation DELETE_COMPLETE; bucket dọn riêng |

Đường dẫn: `evidence/terraform-apply.log` và `evidence/cloudformation/screenshots/`. Gói CloudFormation có README, manifest SHA-256 và 27 ảnh gốc. Lần CF đã báo cáo có ảnh terminal nhưng không có transcript lịch sử đầy đủ vì lúc đó chưa bật Start-Transcript. Quy trình ở trên bổ sung transcript cho lần chạy sau; không tái tạo log giả.

Ảnh cần thấy lệnh/tên/ID và kết quả. Ảnh cấu hình không thay thế phép thử SSH/curl. Không dùng ảnh Terraform làm minh chứng CF; IP/ID của lần chạy mới sẽ khác ảnh cũ.

## 8. Lỗi thường gặp

| Lỗi | Kiểm tra và xử lý |
| --- | --- |
| `No valid credential sources found` | Chạy `aws login --profile nt548`, rồi kiểm tra STS qua nt548-terraform |
| `no matching EC2 Key Pair found` | Kiểm tra key đúng account/region và đúng tên; file PEM có trên máy chưa chứng minh key tồn tại trên AWS |
| `Too many command line arguments` khi plan | Dùng `terraform plan "-out=lab1.tfplan"` trong PowerShell |
| `Can't open user config file` | Khai báo lại biến đường dẫn SSH config, kiểm tra Test-Path |
| `Connection timed out` | Đối chiếu IP nguồn hiện tại với SG /32; kiểm tra public IP, instance Running/status checks, route IGW; giữ đúng mạng khi thử |
| `Permission denied (publickey)` | Đã tới SSH nhưng xác thực lỗi; kiểm tra user ubuntu và PEM đúng key pair |
| `UNPROTECTED PRIVATE KEY FILE` | Sửa quyền PEM bằng icacls theo bước 4 |
| S3 `AccessDenied` | Kiểm tra inline policy đúng account, tên bucket và prefix lab1/ |
| CF `ROLLBACK_COMPLETE` | Đọc Events của root/nested stack tìm nguyên nhân; xử lý rồi xóa stack lỗi trước khi tạo lại |
| CF `DELETE_FAILED` | Xem Events, xử lý tài nguyên phụ thuộc rồi xóa lại; chưa ghi hoàn tất |

## 9. Cộng tác và lưu mã

Terraform state nằm ngoài Git; không để hai máy apply/destroy cùng một bộ hạ tầng với hai state riêng. Người phụ trách hạ tầng thực hiện các thao tác AWS; các thành viên khác làm nhánh riêng, bàn giao đầu vào/đầu ra và dùng pull request.

```powershell
Set-Location $repoRoot
git switch -c docs/lab1-update
git status --short
git add -- README.md lab1/README.md lab1/docs/README.md
# Thêm riêng các thư mục minh chứng đã kiểm tra khi cần.
git commit -m "docs: update Lab 1 run instructions"
git push -u origin docs/lab1-update
```

Không dùng git add . khi chưa xem danh sách thay đổi. Không commit PEM, credentials, terraform.tfvars, tfstate, tfplan hoặc packaged.yaml. Khi mở PowerShell mới, khai báo lại các biến đường dẫn/profile; biến trong phiên cũ không tự được giữ.

## 10. Hướng dẫn liên quan

- [Terraform chi tiết](terraform/README.md)
- [CloudFormation chi tiết và policy S3](cloudformation/README.md)
- [Test Terraform/AWS](tests/README.md)
- [Test CloudFormation](tests/cloudformation.md)
- [Trạng thái Lab 1](docs/README.md)
- [AWS CLI login và credential process](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html)
- [Nested stacks và package](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-nested-stacks.html)
