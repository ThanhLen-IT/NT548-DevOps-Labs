# Lab 1 - Trạng thái thực hiện

## Terraform: đã có mã cho toàn bộ hạ tầng

Mã nguồn có đủ 5 module, cấu hình mẫu, output, test mô phỏng và hướng dẫn chạy tại [terraform/README.md](../../terraform/README.md).

Người thực hiện đã xác nhận mốc VPC cũ chạy 4 test thành công và lập plan 5 tài nguyên trên tài khoản AWS thật. Mốc đầy đủ hiện thêm NAT, route tables, SG riêng và EC2; cần chạy lại init/validate/test/plan và triển khai trước khi ghi nhận các kiểm thử AWS.

| Hạng mục | Trạng thái |
| --- | --- |
| Terraform VPC, subnet, IGW, Default SG | Có mã; mốc VPC đã được người thực hiện kiểm tra test/plan |
| Terraform NAT, route tables, SG riêng, EC2 | Có mã; chờ triển khai và kiểm thử AWS |
| Bộ test Terraform mô phỏng | 10 test; kiểm tra kết quả workflow mới nhất |
| CloudFormation | Chưa thực hiện |
| Kiểm thử SSH/NAT và minh chứng AWS đầy đủ | Chưa chạy |
| Báo cáo Word đầy đủ | Chưa lập |

Test mô phỏng không thay thế minh chứng tài nguyên AWS thật. Cập nhật trạng thái và ảnh/log sau mỗi lần triển khai.
