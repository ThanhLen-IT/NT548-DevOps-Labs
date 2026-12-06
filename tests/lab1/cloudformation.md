# Kiểm thử AWS thật - Câu 2 CloudFormation

Chỉ dùng tài nguyên có tên/tag nt548-lab1-cf và ID từ Outputs của root stack. Đã triển khai và kiểm thử AWS ngày 06/12/2026; SSH public/private và curl qua NAT thành công. Root stack, năm nested stack và bucket S3 đã được dọn. Bảng dưới mô tả tiêu chí đối chiếu cho lần chạy lại; phải lưu bằng chứng của lần chạy mới.

| Kiểm thử | Kết quả mong đợi | Minh chứng cần lưu |
| --- | --- | --- |
| VPC/subnet | Một VPC /16; hai subnet /24 cùng AZ; public bật auto IP, private tắt | Resource map, Subnets |
| IGW/route tables | IGW attached; public 0.0.0.0/0 qua IGW; private qua NAT; đúng subnet associations | Routes và associations |
| NAT/EIP | Available ở public subnet, có EIP | NAT details |
| SG | Public TCP22 từ IP /32; private TCP22 từ Public SG | Inbound SG |
| Default SG | Do AWS tự tạo, xuất đúng ID; không được gắn vào EC2 | Default SG và EC2 Security |
| EC2 | Hai máy Running/status checks OK; private không có public IP | Instances/Details |
| SSH public | Từ Windows đăng nhập ubuntu; hostname/IP đúng public EC2 | Terminal |
| SSH private | Qua ProxyJump public, private key vẫn trên Windows | SSH config và terminal |
| Internet qua NAT | Curl từ private trả về IP trùng NatPublicIp | Curl và root Outputs |

Default SG bản CloudFormation giữ rule mặc định AWS, khác bản Terraform. Không ghi default SG trống ở Câu 2. Chụp cấu hình thực tế và xác nhận cả hai EC2 dùng SG riêng.

Tài liệu lệnh: [cloudformation/README.md](../../cloudformation/README.md). Kiểm tra tĩnh bằng cfn-lint không thay thế test AWS. Nếu kết nối lỗi, ghi thông báo/điều kiện thử, không tự ghi Đạt.
