# Lab 1 - CloudFormation

## Mô hình và trạng thái

Template gốc `main.yaml` gọi năm nested stack trong `modules/`: VPC, NAT Gateway, route tables, Security Groups và EC2. Cùng mô hình mạng như Terraform; tên tài nguyên có tiền tố `nt548-lab1-cf` để phân biệt.

Đã kiểm tra tĩnh và triển khai AWS thực tế ngày 06/12/2026: root stack và năm nested stack CREATE_COMPLETE; SSH public/private và Internet qua NAT thành công; sau đó cả sáu stack DELETE_COMPLETE và bucket S3 được xóa. Minh chứng trong lab1/evidence/cloudformation/. Khi chạy lại, ghi kết quả mới và không dùng IP Terraform cũ.

VPC: `10.54.0.0/16`; public subnet `10.54.1.0/24`; private subnet `10.54.2.0/24`; cùng AZ đầu tiên khả dụng trong region. Public EC2 có IPv4 public; private EC2 không có. NAT/EIP ở public subnet; public route qua IGW, private route qua NAT. SSH public chỉ từ IPv4 /32; SSH private chỉ từ Public SG. Hai EC2 Ubuntu 24.04 AMD64, IMDSv2 bắt buộc, EBS gp3 10 GiB mã hóa.

**Default SG:** AWS tự tạo default SG khi tạo VPC; module xuất `DefaultSecurityGroupId`. CloudFormation không sửa rule của SG mặc định này; nó giữ rule mặc định AWS (inbound từ chính SG, outbound ra ngoài). Hai EC2 dùng SG riêng, không gắn default SG. Điều này khác bản Terraform đã xóa rule của default SG. Báo cáo Câu 2 phải ghi đúng sự khác biệt, không ghi default SG trống. Xem [AWS::EC2::VPC](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-ec2-vpc.html).

## 1. Chuẩn bị

Từ gốc repo, cập nhật mã trên `main`, sau đó vào thư mục `lab1/`. Các lệnh `cloudformation/...` và `evidence/...` bên dưới tính từ `lab1/`. Công cụ Terraform và AWS CLI đã có; CloudFormation dùng AWS CLI, không cần cài thêm một CLI riêng.

```powershell
git switch main
git pull --ff-only origin main
Set-Location .\lab1
aws login --profile nt548
aws sts get-caller-identity --profile nt548-terraform --no-cli-pager
```

Đối chiếu account `978573505812`, IAM user `nt548-lab1`; region dùng `ap-southeast-1`. Key pair `nt548-lab1-key` ở Singapore và PEM trên Windows được tái sử dụng. Có thể kiểm tra:

```powershell
aws ec2 describe-key-pairs --key-names nt548-lab1-key --region ap-southeast-1 --profile nt548-terraform --no-cli-pager
```

IAM user cần quyền CloudFormation, EC2/VPC, đọc SSM và đọc/ghi bucket S3 chứa template. Ba nhóm quyền đầu đã được cấu hình khi làm Terraform; quyền S3 cần kiểm tra/bổ sung. File `iam-artifacts-policy.example.json` là policy giới hạn vào bucket template lab; thay `ACCOUNT_ID` bằng account thực tế trước khi quản trị viên gắn vào IAM user. Không tạo access key mới hoặc dùng root trong Terraform.

Sau khi đăng nhập và kiểm tra danh tính, lưu log của lần thực hành mới:

```powershell
New-Item -ItemType Directory -Path ".\evidence\cloudformation" -Force | Out-Null
Start-Transcript -Path ".\evidence\cloudformation\cloudformation-run.log" -Append
```

Lần CloudFormation đã báo cáo có 27 ảnh gốc, không có transcript lịch sử đầy đủ. Hướng dẫn này bổ sung transcript cho lần thực hành sau.

## 2. Bucket chứa template

Nested stacks cần template trên S3. Lệnh `package` sẽ tải các file module lên S3 và viết lại TemplateURL trong file packaged. Quy trình chính thức: [nested stacks](https://docs.aws.amazon.com/AWSCloudFormation/latest/UserGuide/using-cfn-nested-stacks.html).

```powershell
$cfRegion = "ap-southeast-1"
$cfProfile = "nt548-terraform"
$cfStackName = "nt548-lab1-cf"
$cfAccount = (aws sts get-caller-identity --profile $cfProfile --query Account --output text --no-cli-pager).Trim()
if ($LASTEXITCODE -ne 0 -or $cfAccount -ne "978573505812") { throw "Kiem tra lai tai khoan AWS." }
$cfBucket = "nt548-lab1-artifacts-$cfAccount-$cfRegion"
```

Chỉ tạo bucket một lần, đúng region (nếu đã có bucket của chính lab thì dùng lại):

```powershell
aws s3api create-bucket --bucket $cfBucket --region $cfRegion --create-bucket-configuration LocationConstraint=$cfRegion --profile $cfProfile --no-cli-pager
aws s3api put-public-access-block --bucket $cfBucket --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true --region $cfRegion --profile $cfProfile --no-cli-pager
```

Bucket không cần public. Dừng và xử lý nếu có AccessDenied hoặc BucketAlreadyExists; không lấy bucket thuộc người khác.

## 3. Kiểm tra và đóng gói

Kiểm tra cú pháp bằng API cho sáu template, dừng ngay khi lỗi:

```powershell
$cfTemplates = @(".\cloudformation\main.yaml") + @(Get-ChildItem ".\cloudformation\modules\*.yaml" | Select-Object -ExpandProperty FullName)
foreach ($cfTemplate in $cfTemplates) {
    Write-Host "Validating $cfTemplate"
    aws cloudformation validate-template --template-body "file://$cfTemplate" --region $cfRegion --profile $cfProfile --no-cli-pager
    if ($LASTEXITCODE -ne 0) { throw "Template khong hop le: $cfTemplate" }
}
aws cloudformation package --template-file .\cloudformation\main.yaml --s3-bucket $cfBucket --s3-prefix lab1 --output-template-file .\cloudformation\packaged.yaml --region $cfRegion --profile $cfProfile
```

Chỉ tiếp tục khi package thành công. File packaged và plan/state không commit. Workflow repo dùng `cfn-lint` để kiểm tra sâu hơn; validate-template không thay thế triển khai hoặc test kết nối.

## 4. Triển khai

Đọc IPv4 mạng đang dùng, giữ kết nối mạng ổn định trong lúc kiểm thử:

```powershell
$cfIpText = (Invoke-RestMethod "https://checkip.amazonaws.com").Trim()
$cfIp = [System.Net.IPAddress]::Parse($cfIpText)
if ($cfIp.AddressFamily -ne [System.Net.Sockets.AddressFamily]::InterNetwork) { throw "Can IPv4 public." }
$cfSshCidr = "$cfIpText/32"
```

Lệnh sau tạo tài nguyên AWS thật (EC2, EBS, NAT Gateway, IPv4 public có thể phát sinh phí):

```powershell
aws cloudformation deploy --template-file .\cloudformation\packaged.yaml --stack-name $cfStackName --parameter-overrides ProjectName=nt548-lab1-cf VpcCidr=10.54.0.0/16 AllowedSshCidr=$cfSshCidr KeyName=nt548-lab1-key InstanceType=t3.micro --tags Course=NT548 Lab=Lab1 ManagedBy=CloudFormation Project=nt548-lab1-cf --region $cfRegion --profile $cfProfile --no-cli-pager
```

Không cần CAPABILITY_IAM vì template không tạo IAM/Lambda. Chờ CREATE_COMPLETE trước khi ghi thành công. Khi lỗi, xem Events của root stack và nested stack liên quan; không deploy lặp khi root stack còn ROLLBACK_COMPLETE (phải xem nguyên nhân và xóa stack lỗi trước).

```powershell
aws cloudformation describe-stacks --stack-name $cfStackName --region $cfRegion --profile $cfProfile --query "Stacks[0].{Status:StackStatus,Outputs:Outputs}" --output json --no-cli-pager
aws cloudformation list-stack-resources --stack-name $cfStackName --region $cfRegion --profile $cfProfile --output table --no-cli-pager
```

Chụp root stack CREATE_COMPLETE, Resources có năm nested stack và Outputs. Sau đó chụp tài nguyên mạng/SG/EC2 của bản `nt548-lab1-cf`, tương tự Câu 1.

## 5. SSH và kiểm thử

Lấy Outputs thành biến để tránh dùng nhầm địa chỉ Terraform đã xóa:

```powershell
$cfOutputRows = aws cloudformation describe-stacks --stack-name $cfStackName --region $cfRegion --profile $cfProfile --query "Stacks[0].Outputs" --output json --no-cli-pager | ConvertFrom-Json
if ($LASTEXITCODE -ne 0) { throw "Khong doc duoc Outputs." }
$cfOutputs = @{}
foreach ($cfOutput in $cfOutputRows) { $cfOutputs[$cfOutput.OutputKey] = $cfOutput.OutputValue }
aws ec2 wait instance-status-ok --instance-ids $cfOutputs.PublicInstanceId $cfOutputs.PrivateInstanceId --region $cfRegion --profile $cfProfile
```

Sau khi wait thành công, tạo file config riêng, giữ PEM trên Windows:

```powershell
$cfKey = (Resolve-Path "D:\Workspaces\Nt548-DevOps\Labs\NT548-DevOps-Labs\AWS-Key\nt548-lab1-key.pem").Path.Replace('\', '/')
$cfSshDirectory = Join-Path $env:USERPROFILE ".ssh"
New-Item -ItemType Directory -Path $cfSshDirectory -Force | Out-Null
$cfSshConfig = Join-Path $cfSshDirectory "nt548-lab1-cf.config"
@"
Host nt548-cf-public
    HostName $($cfOutputs.PublicInstanceIp)
    User ubuntu
    IdentityFile "$cfKey"
    IdentitiesOnly yes

Host nt548-cf-private
    HostName $($cfOutputs.PrivateInstanceIp)
    User ubuntu
    IdentityFile "$cfKey"
    IdentitiesOnly yes
    ProxyJump nt548-cf-public
"@ | Set-Content -Path $cfSshConfig -Encoding ascii

ssh -F "$cfSshConfig" nt548-cf-public
```

Trong Ubuntu chạy `hostname`, `ip -4 -br addr`; chụp rồi `exit` về PowerShell. Tiếp tục:

```powershell
ssh -F "$cfSshConfig" nt548-cf-private
```

Trong private EC2 chạy:

```bash
hostname
ip -4 -br addr
curl -4 -fsS --connect-timeout 10 --max-time 20 https://checkip.amazonaws.com
```

Đối chiếu IP curl với `$cfOutputs.NatPublicIp` trong PowerShell. Chỉ đánh Đạt khi đã chạy và đối chiếu thành công. Xem bảng [kiểm thử Câu 2](../tests/cloudformation.md).

Nếu IP mạng thay đổi, đọc IP mới và cập nhật `$cfSshCidr`, chạy lại deploy với cùng tên stack và template, rồi kiểm tra rule SSH. Không mở 0.0.0.0/0.

## 6. Dọn sau khi lưu đủ ảnh

Xóa root stack; CloudFormation tự xóa nested stacks và tài nguyên, không xóa key có sẵn:

```powershell
aws cloudformation delete-stack --stack-name $cfStackName --region $cfRegion --profile $cfProfile --no-cli-pager
aws cloudformation wait stack-delete-complete --stack-name $cfStackName --region $cfRegion --profile $cfProfile
```

Chỉ ghi xóa thành công khi wait có exit code 0 và tài nguyên AWS của stack không còn. Nếu DELETE_FAILED, xem Events để xử lý. Bucket template được tạo riêng nên không nằm trong root stack; sau khi không dùng cho Lab 2, có thể dọn **đúng bucket lab**:

```powershell
aws s3 rm "s3://$cfBucket/lab1/" --recursive --region $cfRegion --profile $cfProfile
aws s3api delete-bucket --bucket $cfBucket --region $cfRegion --profile $cfProfile --no-cli-pager
```

Kết thúc ghi log bằng `Stop-Transcript`. Không xóa bucket dùng chung hoặc thư mục khác. Để chạy lại, khởi tạo lại các biến PowerShell ở bước 2.
