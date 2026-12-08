# Minh chứng Lab 2 – Câu 1

Ảnh dùng trong báo cáo `BaoCao_Lab2_NT548_Cau1.docx`, đánh số theo hình của báo cáo. Ảnh chụp từ các lần chạy thật ngày 07/12/2026 (vùng ap-southeast-2).

| Hình | Nội dung | File |
| --- | --- | --- |
| Hình 1.1 | Sơ đồ pipeline | `hinh_1_01_pipeline_diagram.png` |
| Hình 1.2 | Stack bootstrap CREATE_COMPLETE và Outputs | `hinh_1_02_bootstrap_stack.png` |
| Hình 1.3 | S3 bucket lưu remote state | `hinh_1_03_s3_state_bucket.png` |
| Hình 1.4 | Trust relationships của role apply và plan | `hinh_1_04_iam_roles_trust_a.png`, `hinh_1_04_iam_roles_trust_b.png` |
| Hình 1.5 | Biến GitHub Actions | `hinh_1_05_github_variables.png` |
| Hình 1.6 | Checkov lần đầu: 44 đạt, 13 thất bại | `hinh_1_06_checkov_first_scan.png` |
| Hình 1.7 | Checkov sau xử lý: 0 thất bại, 3 bỏ qua | `hinh_1_07_checkov_after_config.png` |
| Hình 1.8 | Pull request: validate, checkov, plan xanh; apply bỏ qua | `hinh_1_08_pr_checks_green.png` |
| Hình 1.9 | Plan: 21 to add | `hinh_1_09_plan_summary.png` |
| Hình 1.10 | Apply complete: 21 added và outputs | `hinh_1_10_apply_success_a.png`, `hinh_1_10_apply_success_b.png` |
| Hình 1.11 | Role plan và role apply trong log | `hinh_1_11_identity_roles_a.png`, `hinh_1_11_identity_roles_b.png` |
| Hình 1.12 | VPC, EC2, NAT Gateway trên Console | `hinh_1_12_aws_console_a.png`, `hinh_1_12_aws_console_b.png`, `hinh_1_12_aws_console_c.png` |
| Hình 1.13 | terraform.tfstate trên S3; git ls-files không có state | `hinh_1_13_s3_state_a.png`, `hinh_1_13_s3_state_b.png` |
| Hình 1.14 | Checkov thất bại với rule SSH 0.0.0.0/0 | `hinh_1_14_fail_checkov.png` |
| Hình 1.15 | Diff thêm tag Owner và plan 0 add, 17 change, 0 destroy | `hinh_1_15_change_tag_a.png`, `hinh_1_15_change_tag_b.png` |
| Hình 1.16 | Apply: 0 added, 17 changed, 0 destroyed | `hinh_1_16_change_apply.png` |
| Hình 1.17 | Plan: No changes | `hinh_1_17_no_changes.png` |
| Hình 1.18 | Destroy complete: 21 destroyed | `hinh_1_18_destroy.png` |

## Số liệu chính từ các lần chạy

| Kịch bản | Kết quả quan sát |
| --- | --- |
| Pull request #3 (nhánh `feat/lab2-cau1-ci`) | validate 27 s, Checkov 39 s, plan 29 s thành công; apply bỏ qua; `Plan: 21 to add, 0 to change, 0 to destroy` |
| Merge vào `main` | `Apply complete! Resources: 21 added, 0 changed, 0 destroyed`; NAT Gateway tạo trong 1 phút 27 giây |
| Nhánh thử `test/t4-checkov` (không merge) | Job Checkov thất bại sau 34 s; plan, apply, destroy bị bỏ qua |
| Thêm tag `Owner` vào `default_tags` | Plan `0 to add, 17 to change, 0 to destroy`; apply `0 added, 17 changed, 0 destroyed` |
| Chạy lại không đổi | `No changes. Your infrastructure matches the configuration.` |
| Workflow destroy | `Destroy complete! Resources: 21 destroyed` (NAT Gateway xóa trong 1 phút 1 giây) |

Kịch bản lỗi định dạng và lỗi `validate` (T2, T3) không được thực hiện; chỉ thực hiện kịch bản Checkov chặn rule SSH mở ra Internet (T4).
