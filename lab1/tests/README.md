# Kiểm thử Lab 1

## Kiểm thử cấu hình Terraform không dùng AWS

Trong `lab1/terraform/`, chạy `terraform init`, `terraform validate` và `terraform test`.

Hai file trong `lab1/terraform/tests/` dùng mock AWS provider, chạy 10 test cho VPC/subnet/DNS/Default SG, route qua IGW/NAT, SSH theo nguồn, vị trí EC2, IMDSv2, EBS mã hóa và từ chối cấu hình sai.

## Bộ kiểm thử AWS cần thực hiện sau triển khai

| Mã | Kiểm tra | Kết quả mong đợi | Hiện trạng |
| --- | --- | --- | --- |
| TC01 | VPC và subnet | CIDR, AZ và liên kết đúng thiết kế | Chưa chạy AWS |
| TC02 | IGW và public route | IGW gắn VPC, public route ra IGW | Chưa chạy AWS |
| TC03 | NAT và private route | NAT ở subnet public, private route ra NAT | Chưa chạy AWS |
| TC04 | Default SG | Ingress/egress đúng cấu hình | Chưa chạy AWS |
| TC05 | Public EC2 SSH | SSH được từ IP đã cho phép | Chưa chạy AWS |
| TC06 | Private EC2 SSH | SSH được qua Public EC2 | Chưa chạy AWS |
| TC07 | Private Internet | Private EC2 truy cập Internet qua NAT | Chưa chạy AWS |
| TC08 | Truy cập không được phép | Kết nối từ nguồn không được phép bị chặn | Chưa chạy AWS |

Ghi kết quả và minh chứng riêng cho bản Terraform và CloudFormation. Test chưa chạy phải giữ trạng thái chưa chạy.
