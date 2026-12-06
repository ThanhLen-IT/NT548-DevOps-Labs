# Kiểm thử Lab 1

## Trạng thái thực tế

Lab 1 đã được triển khai và kiểm thử trên AWS ngày 06/12/2026. Terraform và CloudFormation đều đã kiểm tra cấu hình hạ tầng, SSH vào public EC2, SSH vào private EC2 qua public EC2 và truy cập Internet từ private EC2 qua NAT. Sau đó nhóm đã xóa cả hai bộ hạ tầng; bucket template CloudFormation cũng đã được xóa.

Bảng dưới ghi kết quả của lần thực hành đã báo cáo. Các IP/ID là dữ liệu lịch sử để đối chiếu minh chứng, không phải tài nguyên đang chạy. Không cần triển khai lại chỉ để thay các dòng trạng thái cũ trong tài liệu.

## Kiểm thử cấu hình Terraform không dùng AWS

Kết quả đã ghi nhận: `terraform validate` hợp lệ; `terraform test` đạt **10 passed, 0 failed** với mock AWS provider. Bộ test này kiểm tra cấu hình, không tạo tài nguyên AWS và không thay thế phép thử SSH/NAT thực tế.

Nếu cần chạy lại bộ kiểm thử mô phỏng, từ gốc repo vào `lab1/terraform/` rồi chạy:

```powershell
terraform init
terraform fmt -check -recursive
terraform validate
terraform test
```

Hai file trong `lab1/terraform/tests/` kiểm tra VPC/subnet/DNS/Default SG, route qua IGW/NAT, SSH theo nguồn, vị trí EC2, IMDSv2, EBS mã hóa và từ chối cấu hình sai.

## Kết quả đối chiếu và kiểm thử AWS đã thực hiện

| Mã | Nội dung | Terraform | CloudFormation | Căn cứ trong báo cáo |
| --- | --- | --- | --- | --- |
| TC01 | VPC và subnet | Đạt: VPC 10.54.0.0/16; subnet public/private đúng cấu hình | Đạt: cùng mô hình mạng, đúng VPC của stack | Hình 1.4; Hình 2.5 |
| TC02 | IGW và public route | Đạt: route mặc định qua IGW, đúng public subnet association | Đạt: public route qua IGW ở trạng thái Active | Hình 1.5a–1.5b; Hình 2.5 |
| TC03 | NAT và private route | Đạt: NAT Available ở public subnet, private route qua NAT | Đạt: NAT Available; private route qua NAT ở trạng thái Active | Hình 1.5c–1.6; Hình 2.5 |
| TC04 | Default SG và SG riêng | Đã đối chiếu: default SG có ingress/egress trống; EC2 dùng SG riêng | Template giữ default SG do AWS tạo; hai EC2 dùng SG riêng. Không kết luận default SG trống như Terraform | Hình 1.7; template và Hình 2.6 |
| TC05 | SSH vào public EC2 | Đạt: SSH vào 13.212.84.237; hostname/IP nội bộ khớp 10.54.1.29 | Đạt: SSH vào 54.179.228.140; IP nội bộ 10.54.1.24 | Hình 1.9a–1.9b; Hình 2.7 |
| TC06 | SSH vào private EC2 qua public EC2 | Đạt: truy cập private IP 10.54.2.152 bằng ProxyJump | Đạt: truy cập private IP 10.54.2.160 bằng ProxyJump | Hình 1.10a–1.10b; Hình 2.8 |
| TC07 | Internet từ private EC2 qua NAT | Đạt: curl trả về 54.179.62.119, trùng NAT EIP | Đạt: curl trả về 13.251.83.98, trùng NatPublicIp của stack | Hình 1.11; Hình 2.9 |

Nguồn SSH cuối cùng khi kiểm thử thành công là IP mạng 4G `171.253.179.68/32`. Ảnh Security Group Terraform ở lần cấu hình ban đầu có nguồn `117.5.143.12/32`; báo cáo đã ghi rõ việc cập nhật IP bằng Terraform.

## Phép thử chặn truy cập chưa có minh chứng riêng

TC08 trong checklist ban đầu là kết nối từ nguồn không được phép để xác nhận bị chặn. Chưa có bằng chứng của một phép thử độc lập, có kiểm soát cho tình huống này, nên **chưa ghi nhận PASS**. Timeout trong lúc đổi IP mạng không được dùng thay cho phép thử này.

Mục này không phủ nhận các kết quả SSH/NAT đã thực hiện ở bảng trên. Khi báo cáo phạm vi kiểm thử, phân biệt việc đối chiếu rule Security Group với việc chủ động thử kết nối từ nguồn bị cấm; không tuyên bố đã chạy TC08.

## Dọn tài nguyên và minh chứng

- Terraform: đã xóa 21 tài nguyên; `terraform state list` trống. Minh chứng: Hình 1.12.
- CloudFormation: root stack và năm nested stack đều DELETE_COMPLETE; template và bucket S3 đã xóa. Minh chứng: Hình 2.10a–2.10b.
- [Trạng thái thực hiện và link báo cáo](../docs/README.md).
- [Log Terraform](../evidence/terraform-apply.log).
- [Ảnh CloudFormation, README và manifest](../evidence/cloudformation/README.md).
- [Tiêu chí kiểm thử CloudFormation khi chạy lại](cloudformation.md).
