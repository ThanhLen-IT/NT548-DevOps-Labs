# Lab 1 - Trạng thái thực hiện

## Câu 1 Terraform

Đã có đủ năm module và hướng dẫn trong [terraform/README.md](../../terraform/README.md). Người thực hiện xác nhận: validate hợp lệ; 10 test mock đạt; tạo 21 tài nguyên trên AWS; SSH public/private và curl private ra NAT EIP 54.179.62.119 thành công. Đã xóa 21 tài nguyên và terraform state list trống. Key pair có sẵn giữ lại.

Ảnh và kết quả được lưu trong báo cáo Google Docs. Ảnh Public SG ban đầu dùng 117.5.143.12/32; lần SSH thành công sau cùng dùng mạng 4G và nguồn 171.253.179.68/32. Cần phân biệt thời điểm khi đối chiếu ảnh.

## Câu 2 CloudFormation

Có mã root và năm nested template, hướng dẫn package/deploy/SSH/dọn, policy S3 mẫu giới hạn bucket lab, bảng test và workflow cfn-lint.

**Chưa triển khai hoặc kiểm thử CloudFormation trên AWS.** Không dùng ảnh Câu 1 cho Câu 2. Default SG AWS tự tạo, giữ rule mặc định và không gắn vào hai EC2; không ghi nó trống như Terraform.

Bước tiếp: lấy mã, kiểm tra IAM/S3, tạo bucket template, validate/package, rồi deploy. Hướng dẫn: [cloudformation/README.md](../../cloudformation/README.md). Cập nhật trạng thái theo kết quả thực tế.
