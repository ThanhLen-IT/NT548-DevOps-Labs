# NT548-DevOps-Labs
NT548 - AWS Infrastructure and CI/CD with Terraform, CloudFormation and Jenkins

## Trạng thái

Đang phát triển Lab 1 trên nhánh `feat/lab1-infrastructure`. Mã Terraform đã có đủ 5 module VPC, NAT Gateway, route tables, Security Groups và EC2 để kiểm tra và triển khai. CloudFormation và báo cáo đầy đủ sẽ thực hiện tiếp.

| Nội dung | Vị trí |
| --- | --- |
| Hướng dẫn Terraform trên Windows | [terraform/README.md](terraform/README.md) |
| Trạng thái Lab 1 | [docs/lab1/README.md](docs/lab1/README.md) |
| Kiểm thử Lab 1 | [tests/lab1/README.md](tests/lab1/README.md) |
| Kiểm thử tự động không triển khai AWS | `.github/workflows/lab1-terraform-checks.yml` |

## Phân công

- Người 1: toàn bộ Lab 1, Terraform, CloudFormation, kiểm thử và báo cáo.
- Người 2: Lab 2 Câu 1, GitHub Actions/Checkov; tổng hợp báo cáo Lab 2.
- Người 3: Lab 2 Câu 2, CodeBuild/CodePipeline/cfn-lint/Taskcat.
- Người 4: Lab 2 Câu 3, microservices/Docker/Jenkins/Kubernetes/SonarQube.

Hai lab dùng chung mã hạ tầng trong `terraform/` và `cloudformation/`. Mỗi phần phát triển trên nhánh riêng, kiểm tra rồi tạo pull request vào `main`.
