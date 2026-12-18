# Log diễn tập pipeline trên máy cá nhân (12/12/2026)

Đây là kết quả chạy thử **trên máy cá nhân, không phải trên AWS**. Dùng để kiểm tra mã trước khi dựng EC2, không thay cho minh chứng triển khai chính thức.

Môi trường: Docker Desktop 29.9; Jenkins, SonarQube 26.12 và PostgreSQL chạy từ `ci/docker-compose.ci.yml`; k3s v1.36.7 chạy trong container.

Khác với khi chạy trên EC2:

- Registry cục bộ `localhost:5001` thay cho Docker Hub, nên lệnh `docker login` trong `Jenkinsfile` được đổi sang registry này. Phần còn lại của `Jenkinsfile` giữ nguyên.
- Mã lấy từ bản sao Git cục bộ và build được bấm chạy, nên **chưa kiểm tra webhook GitHub**.
- **Chưa kiểm tra** template EC2 và user data trên AWS.

| Log | Kịch bản | Kết quả quan sát |
| --- | --- | --- |
| `build11_thanh_cong.log` | Mã cuối cùng, không gây lỗi | 9 stage thành công; smoke test đạt; `/health` trả `11-b1bd8a2` |
| `build06_test_that_bai.log` | Sửa sai một giá trị mong đợi trong test | Dừng ở stage Test; không build, push, deploy; bản đang chạy giữ nguyên |
| `build07_quality_gate_that_bai.log` | Thêm một file không có test | Quality Gate `ERROR` (coverage mã mới dưới 70%); dừng trước bước build image |
| `build08_rollback_mot_dich_vu.log` | Manifest `order-service` sai | `product-service` đã đổi image nên được rollback; `order-service` chưa đổi nên giữ nguyên |
| `build09_rollback_ca_hai.log` | `order-service` thoát ngay khi khởi động | `rollout status` hết 180 giây; cả hai dịch vụ rollback về bản trước |

Mã commit trong log thuộc bản sao Git tạm, không có trên GitHub.
