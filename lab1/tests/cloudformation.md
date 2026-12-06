# Kết quả kiểm thử CloudFormation – Lab 1 Câu 2

Nhóm đã triển khai và kiểm thử AWS ngày 06/12/2026 với root stack `nt548-lab1-cf`, region `ap-southeast-1`. Bảng dưới tổng hợp kết quả đã quan sát trong ảnh thực hành.

| Nội dung | Kết quả ghi nhận | Minh chứng trong báo cáo |
| --- | --- | --- |
| Validate template | main.yaml và năm template module đều được validate-template chấp nhận | Hình 2.2 |
| Package | Tải template module lên S3 và tạo packaged.yaml thành công | Hình 2.2 |
| Tạo stack | Root stack và năm nested stack Compute, Nat, Network, Routes, SecurityGroups đều CREATE_COMPLETE | Hình 2.3–2.4 |
| VPC/subnet | VPC 10.54.0.0/16; public subnet 10.54.1.0/24 và private subnet 10.54.2.0/24 trong ap-southeast-1a | Hình 2.5 |
| Định tuyến | Public route 0.0.0.0/0 qua IGW; private route qua NAT; các route Active | Hình 2.5 |
| NAT Gateway | Available trong public subnet; địa chỉ IPv4 public 13.251.83.98 | Hình 2.5 |
| Security Groups | Public SG cho phép TCP/22 từ 171.253.179.68/32; private SG cho phép TCP/22 từ Public SG | Hình 2.6 |
| EC2 | Hai máy Running, 3/3 status checks passed; private EC2 không có public IPv4 | Hình 2.6 |
| SSH public | Đăng nhập được public IP 54.179.228.140; hostname ip-10-54-1-24, IP nội bộ 10.54.1.24 | Hình 2.7 |
| SSH private | Đăng nhập qua ProxyJump public EC2 vào private IP 10.54.2.160; hostname ip-10-54-2-160 | Hình 2.8 |
| Internet qua NAT | Curl từ private EC2 trả về 13.251.83.98, trùng NatPublicIp trong Outputs của root stack | Hình 2.9 |
| Dọn tài nguyên | Root và năm nested stack DELETE_COMPLETE; năm template và bucket S3 đã xóa thành công | Hình 2.10a–2.10b |

Minh chứng gốc: [27 ảnh CloudFormation](../evidence/cloudformation/README.md). Trạng thái chung và liên kết báo cáo: [docs/README.md](../docs/README.md). Lệnh chạy mã: [cloudformation/README.md](../cloudformation/README.md).
