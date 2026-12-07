# Minh chứng Lab 2 – Câu 1

Lưu ảnh/log thật vào thư mục này. Tên file khớp số hình trong báo cáo Word (`BaoCao_Lab2_NT548_Cau1.docx`). Không chụp/hiển thị Access Key hay token; che Account ID khi cần. Không tạo hoặc chỉnh ảnh để thể hiện kết quả chưa xảy ra.

Pipeline không dùng GitHub Environment (không có bước duyệt tay), nên không có ảnh Environment hay ảnh chờ phê duyệt.

Ngoài ảnh, lưu: log từng run (Actions → *Download log archive*), artifact `checkov-report`, artifact `tfplan` (có `plan.txt`), và ghi **URL các run** vào `runs.md` kèm commit SHA, sự kiện kích hoạt, kết quả quan sát.

| Hình | File | Nội dung | Cần chụp |
| --- | --- | --- | --- |
| Hình 1.2 | `c1_01_bootstrap_stack.png` | Stack bootstrap CREATE_COMPLETE và Outputs | CloudFormation → stack nt548-lab2-cau1-bootstrap: tab Events/Resources có CREATE_COMPLETE và tab Outputs (che Account ID nếu cần). |
| Hình 1.3 | `c1_02_s3_state_bucket.png` | S3 bucket lưu remote state | Bucket → Properties: Versioning Enabled, Default encryption; tab Permissions: Block all public access = On. |
| Hình 1.4 | `c1_03_iam_roles_trust.png` | IAM role plan/apply và trust policy OIDC | IAM → Roles → nt548-lab2-cau1-apply → Trust relationships (thấy sub repo:...:environment:aws-lab). Chụp thêm role plan nếu muốn. |
| Hình 1.5 | `c1_04_github_variables.png` | GitHub Actions Variables | Repo → Settings → Secrets and variables → Actions → Variables: thấy đủ 6 biến (che Account ID trong ARN). |
| Hình 1.6 | `c1_05_checkov_first_scan.png` | Checkov quét lần đầu chưa cấu hình: 13 check thất bại | Terminal: cd lab1\terraform; checkov -d . --framework terraform --compact --quiet (hoặc từ gốc repo: checkov -d lab1/terraform --framework terraform --quiet). Thấy dòng Passed checks: 44, Failed checks: 13. |
| Hình 1.7 | `c1_06_checkov_after_config.png` | Checkov sau khi xử lý: 0 thất bại | Log job Checkov trong Actions hoặc terminal chạy lệnh có --config-file: Failed checks: 0, Skipped checks: 3; kèm bảng Summary. |
| Hình 1.8 | `c1_07_pr_checks_green.png` | Pull request: validate, checkov, plan thành công; apply bị bỏ qua (T1) | Trang run (Actions) hoặc PR → phần Checks, thấy đồ thị job: 3 job xanh, apply Skipped. |
| Hình 1.9 | `c1_08_plan_summary.png` | Kết quả terraform plan trong Job Summary | Run → Summary hoặc log bước Terraform plan: dòng Plan: N to add, 0 to change, 0 to destroy. |
| Hình 1.10 | `c1_09_apply_success.png` | Apply thành công và outputs | Log bước Terraform apply: Apply complete! Resources: N added; Summary có Terraform outputs. |
| Hình 1.11 | `c1_10_identity_roles.png` | Role AWS được dùng: plan role và apply role | Log bước Show AWS identity ở job plan (…/nt548-lab2-cau1-plan/…) và job apply (…/nt548-lab2-cau1-apply/…). |
| Hình 1.12 | `c1_11_aws_console_resources.png` | Hạ tầng trên AWS Console | VPC nt548-lab2-tf-vpc, hai EC2, NAT Gateway (có thể ghép 2–3 ảnh). |
| Hình 1.13 | `c1_12_s3_state_object.png` | State trên S3 | S3 → bucket → lab2/cau1/terraform.tfstate (ảnh thứ hai: terminal git ls-files không có tfstate). |
| Hình 1.14 | `c1_13_fail_fmt.png` | Lỗi định dạng làm job validate thất bại, plan không chạy (T2) | Đồ thị job + log bước Check formatting đỏ. |
| Hình 1.15 | `c1_14_fail_validate.png` | Lỗi terraform validate (T3) | Log bước Validate đỏ, plan Skipped. |
| Hình 1.16 | `c1_15_fail_checkov.png` | Checkov chặn rule SSH 0.0.0.0/0 (T4) | Log job Checkov: FAILED CKV_AWS_24 cho resource bad_ssh; plan/apply Skipped. |
| Hình 1.17 | `c1_16_change_plan.png` | Plan sau khi sửa mã: thay đổi tại chỗ (T6) | Diff commit (thêm tag) và Summary plan: N to change, 0 to destroy. |
| Hình 1.18 | `c1_17_change_apply.png` | Apply cập nhật hạ tầng (T6) | Log: Apply complete! Resources: 0 added, N changed, 0 destroyed; run được kích hoạt bởi push. |
| Hình 1.19 | `c1_18_no_changes.png` | Chạy lại không có thay đổi (T7) | Plan: No changes. Your infrastructure matches the configuration. |
| Hình 1.20 | `c1_19_destroy.png` | Destroy qua workflow và Console đã sạch (T9) | Log Destroy complete! Resources: N destroyed và ảnh Console không còn VPC/NAT/EC2. |

## Mẫu `runs.md`

| Kịch bản | URL run | Commit | Sự kiện | Kết quả quan sát |
| --- | --- | --- | --- | --- |
| T1 | | | pull_request | |
