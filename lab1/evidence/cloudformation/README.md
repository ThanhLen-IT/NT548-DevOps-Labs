# Evidence Lab 1 – CloudFormation

Gói minh chứng gồm 27 ảnh gốc người thực hiện gửi trong cuộc hội thoại ngày 06/12/2026 (giờ Việt Nam). Ảnh được đổi tên để đối chiếu với Hình 2.1–2.10 trong báo cáo; không chỉnh sửa nội dung hoặc tái tạo kết quả terminal.

## Vị trí trong repo

Ảnh được lưu tại `lab1/evidence/cloudformation/screenshots/`. Thư mục lồng khi giải nén ZIP đã được gom lại; nội dung ảnh được giữ nguyên. `manifest.json` dùng đường dẫn tương đối từ thư mục chứa manifest.

## Kết quả đã quan sát

- IAM user nt548-lab1 có policy truy cập bucket S3 riêng của lab.
- Bucket nt548-lab1-artifacts-978573505812-ap-southeast-1 được tạo ở Singapore, chặn public.
- Sáu template validate thành công; package tạo packaged.yaml thành công.
- Root stack nt548-lab1-cf và năm nested stack CREATE_COMPLETE.
- VPC vpc-0e73fd72f37c8d31c; public/private route đúng IGW/NAT.
- Hai EC2 Running và 3/3 status checks passed.
- SSH public 54.179.228.140 / private IP 10.54.1.24 thành công.
- SSH private 10.54.2.160 qua public EC2 thành công.
- Curl từ private trả về 13.251.83.98, trùng NatPublicIp trong Outputs.
- Root và năm nested stack DELETE_COMPLETE.
- Đã xóa các template trong prefix lab1/ và bucket S3; ảnh 02_10b_bucket_deleted.png có thông báo remove_bucket thành công.

## Về log

Đây là minh chứng ảnh, không phải bộ log stdout dạng văn bản của lần triển khai. Phiên terminal CloudFormation trước đó chưa được bật Start-Transcript nên không có file transcript lịch sử đầy đủ. Không tái triển khai hoặc tạo log giả để lấp chỗ thiếu.

Có thể lưu thêm kết quả truy vấn trạng thái deleted stack bằng AWS CLI sau khi xóa; phải ghi rõ đây là truy vấn sau xóa, không phải log triển khai. Ở lần thực hành sau, bật Start-Transcript trước khi chạy các lệnh CloudFormation và Stop-Transcript khi kết thúc.

manifest.json ghi tên ảnh gốc và SHA-256 để đối chiếu.
