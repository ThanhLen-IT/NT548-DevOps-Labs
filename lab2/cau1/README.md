# Lab 2 – Câu 1: Terraform tự động hóa bằng GitHub Actions và Checkov

Người phụ trách: **Trần Anh Duy – 24520397** (nhóm 2, lớp NT548.R11). Pipeline dùng lại mã Terraform của Lab 1 trong `lab1/terraform/`, không sao chép sang chỗ khác.

> **Trạng thái:** đã chạy thật trên AWS (vùng Sydney) và GitHub Actions ngày 07/12/2026; kết quả và ảnh minh chứng ở `evidence/` và mục 9.

## 1. Luồng pipeline

| Sự kiện | validate | checkov | plan | apply | destroy |
| --- | :-: | :-: | :-: | :-: | :-: |
| Pull request vào `main` (đổi `lab1/terraform/**`, Checkov, workflow) | ✔ | ✔ | ✔ | – | – |
| Push / merge vào `main` | ✔ | ✔ | ✔ | ✔ (tự chạy, không cần duyệt) | – |
| Chạy tay – `plan` | ✔ | ✔ | ✔ | – | – |
| Chạy tay – `apply` (chỉ trên `main`) | ✔ | ✔ | ✔ | ✔ | – |
| Chạy tay – `destroy` + gõ `destroy` xác nhận (chỉ trên `main`) | ✔ | – | – | – | ✔ |

- `plan` chỉ chạy khi `validate` **và** `checkov` thành công; `apply` chỉ chạy khi `plan` thành công và dùng chính file `tfplan` đã tạo (`terraform apply tfplan`).
- Xác thực AWS bằng **OIDC**, không lưu Access Key trong GitHub. Hai role tách quyền: `nt548-lab2-cau1-plan` (chỉ đọc, dùng cho PR/nhánh `main`) và `nt548-lab2-cau1-apply` (chỉ tin cậy workflow chạy trên nhánh `main`, không dùng được từ pull request).
- **Không dùng GitHub Environment** (repo riêng tư trên gói miễn phí không hỗ trợ), nên không có bước duyệt tay trước `apply`: merge vào `main` là hạ tầng được cập nhật. Vì vậy chỉ merge khi plan trên pull request đã được xem.
- **Remote state** ở S3 (`lab2/cau1/terraform.tfstate`), bật mã hóa, versioning và khóa state bằng `use_lockfile` (Terraform ≥ 1.10, không cần DynamoDB). Workflow tạo file `backend_ci.tf` ngay trong runner nên mã Lab 1 vẫn chạy local như cũ; không có state nào được commit.
- Tài nguyên tạo bởi pipeline dùng `project_name = nt548-lab2-tf` để tách khỏi tên của Lab 1.

## 2. Tệp liên quan

| Đường dẫn | Chức năng |
| --- | --- |
| `.github/workflows/lab2-terraform-pipeline.yml` | Workflow GitHub Actions |
| `lab2/cau1/checkov/.checkov.yaml` | Cấu hình Checkov và các ngoại lệ có lý do |
| `lab2/cau1/bootstrap/bootstrap.yaml` | CloudFormation tạo S3 state bucket, OIDC provider, hai IAM role |
| `lab2/cau1/evidence/` | Danh sách ảnh/log cần chụp và nơi lưu |
| `lab1/terraform/**` | Mã Terraform được pipeline chạy (Người 1). Chỉ thêm 3 dòng comment `# checkov:skip=...`, không đổi hành vi |

## 3. Chuẩn bị

1. Có quyền **Admin** trên repo GitHub để tạo Variables (repo hiện thuộc `ThanhLen-IT`; nhờ chủ repo cấp quyền hoặc tự làm theo mục 4–5). Nếu làm trên fork, đặt `GitHubOrg`/`GitHubRepo` đúng fork vì OIDC kiểm tra tên repo.
2. Một tài khoản AWS có quyền tạo IAM/S3/CloudFormation để chạy bootstrap (IAM user `nt548-lab1` của Lab 1 **không** có quyền IAM; dùng tài khoản quản trị hoặc console).
3. Key pair EC2 `nt548-lab1-key` đã tồn tại ở region dùng cho pipeline (nhóm dùng Sydney `ap-southeast-2`; key phải được tạo ở đúng region này). Pipeline chỉ tham chiếu tên key, không cần file PEM.
4. IP công khai hiện tại của bạn dạng `x.x.x.x/32` để SSH vào Public EC2 khi kiểm thử: `(Invoke-RestMethod "https://checkip.amazonaws.com").Trim()`.

## 4. Bootstrap AWS (làm một lần)

```powershell
aws cloudformation deploy `
  --template-file lab2/cau1/bootstrap/bootstrap.yaml `
  --stack-name nt548-lab2-cau1-bootstrap `
  --capabilities CAPABILITY_NAMED_IAM `
  --region ap-southeast-2 `
  --parameter-overrides GitHubOrg=ThanhLen-IT GitHubRepo=NT548-DevOps-Labs

aws cloudformation describe-stacks --stack-name nt548-lab2-cau1-bootstrap `
  --region ap-southeast-2 --query "Stacks[0].Outputs" --output table
```

- Account đã có OIDC provider `token.actions.githubusercontent.com` thì thêm `CreateOidcProvider=false`.
- Có thể thay bằng console: CloudFormation → Create stack → upload `bootstrap.yaml` → tick xác nhận tạo IAM.
- Ghi lại 4 Outputs: `StateBucketName`, `PlanRoleArn`, `ApplyRoleArn`, `AwsRegion`.

## 5. Cấu hình GitHub

**Settings → Secrets and variables → Actions → tab Variables** (ARN không phải bí mật nên dùng Variables):

| Tên | Giá trị |
| --- | --- |
| `AWS_REGION` | `ap-southeast-2` |
| `TF_STATE_BUCKET` | Output `StateBucketName` |
| `AWS_PLAN_ROLE_ARN` | Output `PlanRoleArn` |
| `AWS_APPLY_ROLE_ARN` | Output `ApplyRoleArn` |
| `ALLOWED_SSH_CIDR` | IP của bạn dạng `x.x.x.x/32` (không dùng `0.0.0.0/0`) |
| `KEY_NAME` | `nt548-lab1-key` |

Không tạo Environment: repo riêng tư gói miễn phí trả 404 ở Settings → Environments.

**Settings → Branches** (khuyến nghị, chỉ làm được nếu gói GitHub cho phép; nếu không thì bỏ qua): bảo vệ `main`, yêu cầu pull request và các status check `Terraform fmt / validate / test`, `Checkov security scan`, `Terraform plan`.

Tương đương dòng lệnh (cần `gh` đã đăng nhập):

```powershell
gh variable set AWS_REGION --body "ap-southeast-2"
gh variable set TF_STATE_BUCKET --body "<StateBucketName>"
gh variable set AWS_PLAN_ROLE_ARN --body "<PlanRoleArn>"
gh variable set AWS_APPLY_ROLE_ARN --body "<ApplyRoleArn>"
gh variable set ALLOWED_SSH_CIDR --body "x.x.x.x/32"
gh variable set KEY_NAME --body "nt548-lab1-key"
```

## 6. Chạy kiểm tra cục bộ trước khi push

Từ **gốc repo** (Terraform ≥ 1.10, Python 3.12):

```powershell
Set-Location lab1\terraform
terraform fmt -check -recursive -diff
terraform init -backend=false -input=false -lockfile=readonly
terraform validate
terraform test
Set-Location ..\..
pip install "checkov==3.4.14"
checkov --config-file lab2/cau1/checkov/.checkov.yaml --quiet
```

Checkov đạt khi báo `Failed checks: 0`. Cảnh báo không truy cập được `api0.prismacloud.io` là bình thường khi chạy offline.

## 7. Kịch bản kiểm thử

Làm lần lượt trên nhánh riêng rồi mở pull request vào `main`. Ảnh minh chứng nằm ở `evidence/README.md`.

| # | Thao tác | Kết quả mong đợi |
| --- | --- | --- |
| T1 | Mở PR chứa workflow + cấu hình Checkov (hoặc sửa nhỏ `lab1/terraform`) | `validate`, `checkov`, `plan` thành công; `apply` bị bỏ qua; Summary có bảng Checkov và đoạn plan |
| T2 | Nhánh thử: làm sai định dạng một file `.tf` (ví dụ thụt dòng sai) | Job `validate` lỗi ở bước *Check formatting*; `plan` không chạy |
| T3 | Nhánh thử: tham chiếu biến không tồn tại (ví dụ `var.khong_ton_tai`) | Lỗi ở bước *Validate*; `plan` không chạy |
| T4 | Nhánh thử: thêm vào `modules/security-groups/main.tf` rule SSH mở ra Internet (snippet bên dưới) | `checkov` lỗi `CKV_AWS_24`; `plan`/`apply` không chạy |
| T5 | Merge PR hợp lệ vào `main`; `apply` tự chạy sau khi merge | `apply` chạy bằng role apply, tạo hạ tầng; Summary có outputs; kiểm tra trên AWS Console |
| T6 | Sửa mã (ví dụ thêm tag `Owner` trong `default_tags` ở `providers.tf`) → PR → merge | Plan chỉ có thay đổi tại chỗ (`to change`, không `destroy`); apply thành công |
| T7 | Chạy lại workflow (dispatch `apply`) khi không đổi gì | Plan báo `No changes`; apply không thêm/sửa/xóa |
| T8 | `aws s3 ls s3://<bucket>/lab2/cau1/`; `git ls-files \| findstr tfstate` | Có `terraform.tfstate` trên S3, Git không chứa state |
| T9 | Dispatch `destroy`, nhập `destroy` | Hạ tầng bị xóa; kiểm tra Console không còn VPC/NAT/EC2 của `nt548-lab2-tf` |

Snippet cho T4 (chỉ dùng ở nhánh thử, **không merge**):

```hcl
resource "aws_vpc_security_group_ingress_rule" "bad_ssh" {
  security_group_id = aws_security_group.public.id
  description       = "test only"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}
```

Khi kiểm tra SSH sau T5 dùng ProxyJump như hướng dẫn Lab 1 với IP từ Summary/Outputs; nguồn SSH được phép là `ALLOWED_SSH_CIDR`. Đổi mạng thì cập nhật variable này rồi chạy dispatch `apply`.

## 8. Checkov – kết quả xử lý

Lần quét đầu không cấu hình (Checkov 3.4.14, quét `lab1/terraform`): 44 đạt, **13 thất bại** thuộc 9 mã check. Không có ngoại lệ hàng loạt: 3 check liên quan bảo mật mạng được bỏ qua **inline ngay trên resource** (check vẫn áp dụng cho tài nguyên mới), 6 check còn lại nằm trong `.checkov.yaml` kèm lý do. Sau xử lý: 0 thất bại, 3 bỏ qua inline.

| Check | Vị trí | Quyết định | Lý do |
| --- | --- | --- | --- |
| `CKV_AWS_88` | `aws_instance.public` | Bỏ qua inline | Public EC2 là bastion bắt buộc có public IP; SSH chỉ mở cho IPv4 /32 |
| `CKV_AWS_130` | `aws_subnet.public` | Bỏ qua inline | Public subnet gán public IP theo thiết kế Lab 1 |
| `CKV_AWS_24` | `aws_vpc_security_group_ingress_rule.private_ssh` | Bỏ qua inline | Báo động giả: nguồn là Public SG, không có CIDR `0.0.0.0/0` |
| `CKV2_AWS_5` | hai Security Group | Config | Báo động giả: SG gắn vào EC2 qua biến giữa các module, Checkov không theo dõi được |
| `CKV_AWS_135` | hai EC2 | Config | `t3.micro` mặc định đã EBS-optimized theo họ instance |
| `CKV_AWS_126` | hai EC2 | Config | Detailed monitoring tính phí; lab ngắn hạn dùng monitoring cơ bản |
| `CKV2_AWS_11` | VPC | Config | VPC Flow Logs cần thêm Log Group/IAM role/KMS và phát sinh phí; đề xuất cải tiến |
| `CKV2_AWS_41` | hai EC2 | Config | EC2 không gọi AWS API nên không gắn IAM role (đặc quyền tối thiểu) |
| `CKV_AWS_394` | `data.aws_availability_zones` | Config | Chỉ dùng `names[0]` cho một AZ duy nhất |

Đã kiểm chứng: thêm rule SSH `0.0.0.0/0` (T4) khiến Checkov thất bại với `CKV_AWS_24` và exit code 1. Các mục cấu hình có thể được Người 1 sửa thật trong Terraform (ví dụ bật `monitoring`, Flow Logs) rồi bỏ khỏi danh sách ngoại lệ.

## 9. Kết quả chạy thực tế

| Kịch bản | Kết quả quan sát |
| --- | --- |
| T1 – pull request hợp lệ | validate, Checkov, plan thành công; apply bỏ qua; `Plan: 21 to add, 0 to change, 0 to destroy` |
| T4 – rule SSH `0.0.0.0/0` (nhánh thử, không merge) | Job Checkov thất bại; plan, apply, destroy bị bỏ qua |
| T5 – merge vào `main` | `Apply complete! Resources: 21 added, 0 changed, 0 destroyed`; outputs khớp AWS Console |
| T6 – thêm tag `Owner` | Plan `0 to add, 17 to change, 0 to destroy`; apply `17 changed` |
| T7 – chạy lại không đổi | `No changes` |
| T8 – state | `lab2/cau1/terraform.tfstate` trên S3; `git ls-files` không có file state |
| T9 – destroy | `Destroy complete! Resources: 21 destroyed` |

T2 (sai định dạng) và T3 (sai tham chiếu) không được thực hiện. Đã quét tĩnh thêm: `actionlint` trên workflow và `cfn-lint` trên `bootstrap.yaml`.

Điều đã gặp khi chạy thật và cách xử lý:
- Repo riêng tư trên gói miễn phí trả 404 ở Settings → Environments, nên pipeline không dùng GitHub Environment; role apply chỉ tin cậy nhánh `main`.
- Lỗi `Not authorized to perform sts:AssumeRoleWithWebIdentity`: claim `sub` của GitHub có dạng `repo:ThanhLen-IT@<ownerId>/NT548-DevOps-Labs@<repoId>:...`; `bootstrap.yaml` có thêm tham số `GitHubOwnerId` và `GitHubRepoId` và chấp nhận cả dạng cũ.
- Bước xuất outputs gọi `terraform output` với nhiều tên; đã đổi thành vòng lặp `terraform output -raw`.
- Tài khoản AWS của nhóm bị giới hạn vùng Sydney (`ap-southeast-2`).

## 10. Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| `Could not assume role with OIDC` / `Not authorized to perform sts:AssumeRoleWithWebIdentity` | Claim `sub` của GitHub có thể kèm ID số (`repo:Org@<ownerId>/Repo@<repoId>:...`). Thêm bước tạm in claim (decode JWT) để xem `sub` thật rồi đặt `GitHubOwnerId`/`GitHubRepoId` trong stack bootstrap cho khớp. Hoặc: sai `AWS_*_ROLE_ARN`; thiếu `id-token: write`; tên repo/nhánh trong stack bootstrap khác thực tế; workflow không chạy trên nhánh `main` (role apply chỉ tin cậy `main`) |
| `failed to get shared config profile, nt548-terraform` | Biến `TF_VAR_aws_profile` chưa được đặt thành rỗng trong job |
| `Error acquiring the state lock` | Có run khác đang chạy; chờ xong. Chỉ `force-unlock` khi chắc chắn không còn tiến trình |
| `AccessDenied` ở S3 hoặc EC2 | Role thiếu quyền hoặc khác region; xem policy trong `bootstrap.yaml` |
| `InvalidKeyPair.NotFound` | Key `KEY_NAME` chưa có ở region của pipeline |
| Validation `allowed_ssh_cidr` | Variable `ALLOWED_SSH_CIDR` trống hoặc không phải `/32` |
| Nút *Run workflow* không hiện | File workflow phải nằm trên nhánh mặc định `main` |

## 11. Dọn tài nguyên và chi phí

NAT Gateway và Elastic IP tính phí theo giờ; destroy ngay sau khi chụp đủ minh chứng.

1. Actions → *Lab 2 Terraform pipeline* → Run workflow → `action = destroy`, `confirm_destroy = destroy`.
2. Kiểm tra Console không còn VPC, NAT Gateway, EIP, EC2 mang tên `nt548-lab2-tf`.
3. Chỉ khi nộp bài xong: làm rỗng bucket state (gồm mọi phiên bản), xóa stack `nt548-lab2-cau1-bootstrap`, rồi xóa bucket (bucket có `DeletionPolicy: Retain`).
