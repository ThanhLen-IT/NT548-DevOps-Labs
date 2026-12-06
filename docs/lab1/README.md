# Lab 1 – Trạng thái thực hiện

Nhóm 2, lớp NT548.R11. Người phụ trách Lab 1: **Khương Thành Lên – 24520949**. Các trạng thái dưới đây dựa trên ảnh và kết quả người thực hiện cung cấp trong ngày 06/12/2026.

## Terraform – hoàn tất thực hành và dọn

- Có đủ 5 module; validate hợp lệ và 10 test mock đạt.
- AWS: tạo 21 tài nguyên; VPC/subnet, IGW, NAT, route tables, SG, hai EC2 được đối chiếu.
- SSH public/private qua ProxyJump thành công. Curl từ private trả về 54.179.62.119, trùng NAT EIP.
- Xóa 21 tài nguyên; terraform state list trống. Key pair có sẵn giữ lại.
- Ảnh SG ban đầu có nguồn 117.5.143.12/32; lần kiểm thử thành công sau cùng dùng mạng 4G 171.253.179.68/32. Báo cáo ghi rõ sự thay đổi này.

## CloudFormation – hoàn tất thực hành và dọn

- Sáu template validate thành công; package lên S3 thành công.
- Root nt548-lab1-cf và năm nested stack CREATE_COMPLETE.
- SSH public 54.179.228.140 / private IP 10.54.1.24 thành công.
- SSH private 10.54.2.160 qua public EC2 thành công.
- Curl private trả về 13.251.83.98, trùng NatPublicIp trong Outputs.
- Root cùng năm nested stack DELETE_COMPLETE; các template và bucket S3 đã xóa thành công.
- Default SG do AWS tự tạo và giữ rule mặc định; EC2 dùng SG riêng. Khác với default SG Terraform có rule trống.

## Mã, minh chứng và báo cáo

- Mã triển khai Terraform: f4128047a52b89b3957c4eafabe6ffb4f0970322.
- Mã triển khai CloudFormation: 07ac935405816648bf326e0ada6a5a8c3aa7600e.
- Commit bổ sung evidence: 976522591aaca25cbd213d7950399435a6c859ec.
- Minh chứng: evidence/lab1/terraform-apply.log và evidence/lab1/cloudformation/ (27 ảnh gốc, README, manifest).
- Lần CF đã chạy chưa bật transcript từ đầu; không có log stdout lịch sử đầy đủ. Quy trình README đã bổ sung Start-Transcript cho lần chạy sau.
- Báo cáo được cập nhật tại [Google Docs](https://docs.google.com/document/d/1XdE0m6RPle8vMaeXH4c5WvPpNpgMXmTibix51Dv8-PQ/edit).

Hướng dẫn chạy lại đầy đủ: [README gốc](../../README.md), [Terraform](../../terraform/README.md), [CloudFormation](../../cloudformation/README.md). Hạ tầng đã xóa nên các IP/ID lịch sử chỉ dùng đối chiếu ảnh; lần triển khai mới phải lấy Outputs mới.
