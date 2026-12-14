# Kế hoạch Lab 2 – Câu 3: CI/CD microservices với Jenkins, Docker, Kubernetes và SonarQube

Người phụ trách: **Phan Văn Duy – 24520396** (Người 4, nhóm 2, lớp NT548.R11). Nhánh làm việc: `lab2-cau3`.

> **Trạng thái (12/12/2026):** mã Giai đoạn 1–3 đã viết xong và pipeline đã diễn tập đủ 9 stage trên máy cá nhân (Jenkins, SonarQube, k3s trong Docker, registry cục bộ). **Chưa chạy gì trên AWS**, chưa push Docker Hub, chưa thử webhook GitHub. Việc còn lại: các ô chưa đánh dấu ở Giai đoạn 0, 2, 3, 4, 5. Kết quả: `README.md` mục 9.

## 1. Yêu cầu của đề (Câu 3 – 4 điểm)

| # | Yêu cầu trong `NT548-BaiTapThucHanh-02.pdf` | Bắt buộc |
| --- | --- | :-: |
| R1 | Dùng Jenkins (hoặc dịch vụ tương tự) tự động **build, test, deploy** ứng dụng microservices trên **Docker** và **Kubernetes** | ✔ |
| R2 | Tích hợp **SonarQube** kiểm tra chất lượng mã nguồn | ✔ |
| R3 | Tích hợp thêm **Snyk hoặc Trivy** kiểm tra bảo mật | Tùy chọn |
| R4 | Mã nguồn trên GitHub, `README.md` hướng dẫn cài môi trường, chạy mã, kiểm tra kết quả | ✔ |
| R5 | Nội dung báo cáo Word phần Câu 3 (gửi Người 2 tổng hợp) | ✔ |

Điều kiện hoàn thành theo file phân công: ứng dụng microservices chạy trên Kubernetes; Jenkins tự động build, test, deploy; SonarQube có kết quả phân tích; một lần sửa mã tạo image mới và cập nhật được ứng dụng trên Kubernetes; tài liệu, minh chứng, nội dung báo cáo đầy đủ.

## 2. Các quyết định kỹ thuật (đã chốt ngày 11/12/2026)

| Hạng mục | Đề xuất | Lý do | Phương án thay thế |
| --- | --- | --- | --- |
| Ngôn ngữ/runtime | Node.js 24 LTS + Express | Máy đã có Node 24; test bằng `node:test` có sẵn (ít phụ thuộc, ít lỗ hổng khi quét image); coverage xuất `lcov` cho SonarQube | Python FastAPI + pytest |
| Số dịch vụ | 2: `product-service`, `order-service` (order gọi product qua HTTP) | Đủ chứng minh giao tiếp dịch vụ, giữ khối lượng nhỏ | Thêm dịch vụ thứ ba nếu còn thời gian |
| Môi trường CI/CD | **1 EC2 riêng** (Ubuntu 24.04, `t3.large` 2 vCPU/8 GB, EBS gp3 40 GB, vùng `us-east-1`, tài khoản AWS Academy Learner Lab): Jenkins + SonarQube chạy bằng Docker Compose, Kubernetes bằng **k3s** 1 node | Đủ RAM cho cả ba; có IP công khai nên nhận được webhook GitHub; tách khỏi hạ tầng Lab 1 của Người 1 | Chạy cục bộ Docker Desktop + kind (miễn phí nhưng không nhận webhook) |
| Tạo EC2 | Template CloudFormation `ci/ec2/ci-server.yaml` (EC2, Security Group, Elastic IP, user data cài Docker + k3s) | Tạo/xóa lặp lại được, không cần cài thêm công cụ (deploy được từ Console) | Tạo tay trên Console |
| Phát triển ứng dụng | Trên máy cá nhân (Node 24 + Docker Desktop) | Không tốn phí EC2 khi viết mã và test | – |
| Registry | **Docker Hub** (repo public) | Miễn phí; k3s kéo image public không cần `imagePullSecret` | ECR (token hết hạn sau 12 giờ, k3s phải làm mới); GHCR (cần quyền trên repo `ThanhLen-IT`) |
| Tag image | `<BUILD_NUMBER>-<git short SHA>`; không deploy tag `latest` | Mỗi lần build có tag duy nhất, truy ngược được commit | – |
| Kích hoạt pipeline | **GitHub webhook** → `http://<Elastic IP>:8080/github-webhook/` | Push là chạy ngay | **Poll SCM** (`H/2 * * * *`) nếu không có quyền Admin repo để tạo webhook |
| Deploy | Thay `IMAGE_PLACEHOLDER` trong manifest bằng image vừa build (`sed`) → `kubectl apply` → `kubectl rollout status`; lỗi thì `rollout undo` | Đơn giản, không cần Helm; mỗi lần deploy chỉ một lần rollout | Kustomize / Helm chart |
| Bảo mật (tùy chọn) | **Trivy** quét image (HIGH, CRITICAL) | Chạy bằng container, không cần tài khoản | Snyk (cần token) |

Quy ước: namespace ứng dụng `demo-app`; port của Service đặt tên `http`; mỗi dịch vụ có `/health`.

## 3. Kiến trúc dự kiến

```
GitHub (nhánh main, thư mục lab2/cau3/)
        │  webhook (hoặc Poll SCM)
        ▼
┌──────────────── EC2 t3.large (Elastic IP) ─────────────────┐
Jenkins (container, có docker CLI, kubectl, Node.js)
  1. Checkout
  2. Install + Unit/Integration test (node:test, coverage lcov)
  3. SonarQube analysis ──► SonarQube (container + PostgreSQL)
  4. Quality Gate (chờ webhook SonarQube → Jenkins)
  5. Docker build 2 image
  6. Trivy scan (tùy chọn)
  7. Push ──► Docker Hub
  8. Deploy ──► k3s (cùng EC2), namespace demo-app
  9. Smoke test sau deploy (gọi order-service → product-service)
└─────────────────────────────────────────────────────────────┘
```

Security Group của EC2 (chỉ mở tối thiểu):

| Cổng | Nguồn | Mục đích |
| --- | --- | --- |
| 22 | IP của bạn `/32` | SSH quản trị |
| 8080 | IP của bạn `/32` + dải `hooks` của GitHub (`https://api.github.com/meta`) | Jenkins UI và webhook |
| 9000 | IP của bạn `/32` | SonarQube UI (Jenkins gọi SonarQube qua network Docker nội bộ) |
| 30080 | IP của bạn `/32` | NodePort của `order-service` để kiểm tra ứng dụng |

Cổng 6443 (API k3s) không mở ra ngoài; Jenkins dùng kubeconfig trỏ tới IP private của EC2.

Kubernetes trong namespace `demo-app`:

- `product-service`: Deployment 2 replica, Service ClusterIP port `http` 3001, readiness/liveness `/health`.
- `order-service`: Deployment 2 replica, Service NodePort `30080` port `http` 3002; đọc địa chỉ product từ **ConfigMap** (`PRODUCT_SERVICE_URL=http://product-service:3001`), giá trị nhạy cảm giả lập (ví dụ `API_KEY`) lấy từ **Secret** (chỉ commit `secret.example.yaml`).

## 4. Cấu trúc thư mục dự kiến

```
lab2/cau3/
├── KE_HOACH.md                 # file này
├── README.md                   # hướng dẫn cài đặt, chạy, kiểm tra, dọn tài nguyên
├── Jenkinsfile                 # Jenkins Script Path: lab2/cau3/Jenkinsfile
├── sonar-project.properties
├── docker-compose.yml          # chạy 2 dịch vụ cục bộ bằng Docker
├── app/
│   ├── product-service/        # src/, test/, package.json, Dockerfile, .dockerignore
│   └── order-service/
├── k8s/
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── secret.example.yaml
│   ├── product-service.yaml    # Deployment + Service
│   └── order-service.yaml
├── ci/
│   ├── ec2/                    # ci-server.yaml (CloudFormation), user-data cài Docker + k3s
│   ├── jenkins/                # Dockerfile (jenkins/jenkins:lts + docker CLI + kubectl + Node), plugins.txt
│   └── docker-compose.ci.yml   # Jenkins + SonarQube + PostgreSQL
├── scripts/
│   └── smoke-test.sh           # kiểm tra sau deploy
└── evidence/
    └── README.md               # danh sách ảnh/log, tên dạng hinh_3_XX_*.png
```

Bổ sung `.gitignore` ở gốc: `node_modules/`, `coverage/`, `.scannerwork/`, `kubeconfig*`. Không commit token Docker Hub/SonarQube, kubeconfig hay Secret thật.

## 5. Kế hoạch theo giai đoạn

Chưa có deadline chính thức; số ngày là ước lượng.

### Giai đoạn 0 – Chuẩn bị (0,5 ngày)

- [x] Bật Docker Desktop trên máy cá nhân để build/chạy thử ứng dụng (đã có: Docker 29.9, kubectl 1.36, Node 24, Git, gh).
- [ ] Cài AWS CLI (máy chưa có) hoặc dùng AWS Console; xác định đúng **account, region `us-east-1`, profile** sẽ dùng và báo nhóm (EC2 tốn phí, khoảng 0,1 USD/giờ cho `t3.large` – kiểm tra lại bảng giá AWS).
- [ ] Key pair `vockey` của Learner Lab; không commit file `.pem`.
- [ ] Tạo tài khoản/Access Token Docker Hub và 2 repo public `product-service`, `order-service`.
- [ ] Tạo repo private trên GitHub cá nhân để chạy Jenkins và webhook; mã hoàn chỉnh đưa về repo nhóm bằng Pull Request.

### Giai đoạn 1 – Ứng dụng và Docker (1–1,5 ngày)

- [x] `product-service`: `GET /health`, `GET /products`, `GET /products/:id` (dữ liệu trong bộ nhớ); `/products` yêu cầu header `x-api-key` khi đặt `INTERNAL_API_KEY`.
- [x] `order-service`: `GET /health`, `POST /orders` gọi `product-service` để kiểm tra sản phẩm và tính tiền; trả 400/404/409/503 tương ứng dữ liệu sai, không có sản phẩm, hết hàng, product-service không phản hồi. Không lưu trạng thái nên chạy nhiều replica được.
- [x] Cấu hình qua biến môi trường: `PORT`, `PRODUCT_SERVICE_URL`, `APP_VERSION` (hiển thị ở `/health` để chứng minh phiên bản mới), `INTERNAL_API_KEY` (sẽ lấy từ Secret), `PRODUCT_TIMEOUT_MS`.
- [x] Test (`node:test`, 31 test, coverage 100% dòng/nhánh): unit test từng route với client giả; test tích hợp chạy thật product-service trên cổng ngẫu nhiên rồi gọi từ order-service; coverage `lcov`.
- [x] Dockerfile multi-stage `node:24-alpine`, chạy user không phải root, có `HEALTHCHECK`; `.dockerignore`.
- [x] `docker-compose.yml`: chạy 2 dịch vụ (order chờ product healthy); `scripts/smoke-test.sh` kiểm tra health, phiên bản, tạo đơn hàng, sản phẩm không tồn tại.
- [ ] Thử build → push → pull image Docker Hub bằng tay.

### Giai đoạn 2 – EC2 và Kubernetes (1 ngày)

- [x] Viết `ci/ec2/ci-server.yaml`: Security Group theo mục 3, Elastic IP, AMI Ubuntu 24.04 lấy qua SSM Parameter của Canonical, user data cài Docker, Docker Compose, k3s (`--write-kubeconfig-mode 644`, `--tls-san <IP private>`, tắt traefik), đặt `vm.max_map_count=262144`, tạo kubeconfig cho Jenkins tại `/opt/ci/kube/config` (trỏ IP private). Đã qua `cfn-lint` (không lỗi).
- [ ] Deploy stack, SSH vào kiểm tra `docker info`, `kubectl get nodes` (node `Ready`).
- [x] Viết manifest ở `k8s/`: Namespace, ConfigMap, `secret.example.yaml` (chỉ để tham khảo; Jenkins tạo Secret từ credential), 2 Deployment (resources, probes, 2 replica, chạy non-root, root filesystem chỉ đọc), 2 Service (port `http`). Đã qua `kubeconform -strict`.
- [ ] Deploy tay bằng image đã push; kiểm tra Pod `Running`, gọi `order-service` → `product-service` thành công.
- [x] Viết `scripts/smoke-test.sh` dùng lại được trong Jenkins (đã viết ở Giai đoạn 1).

### Giai đoạn 3 – Jenkins và SonarQube (1,5 ngày)

- [x] `ci/docker-compose.ci.yml` chạy trên EC2: Jenkins (image tự build từ `ci/jenkins/Dockerfile` + `plugins.txt`), SonarQube Community + PostgreSQL; Jenkins mount `docker.sock`; volume lưu dữ liệu.
- [x] Plugin Jenkins trong `plugins.txt`: Pipeline (`workflow-aggregator`), Pipeline Stage View, Git, GitHub (webhook), Credentials Binding, SonarQube Scanner, Timestamper. Image Jenkins đã build thử thành công trên máy cá nhân (có docker CLI, Node 24, kubectl).
- [ ] Cấu hình Jenkins (tạo tay, xem `README.md` mục 5): credentials `dockerhub-creds`, `app-internal-api-key`, `sonar-token`; global property `DOCKERHUB_USER`; SonarQube server `SonarQube`; tool `SonarScanner`.
- [ ] SonarQube: tạo project `nt548-lab2-cau3`, token, cho phép IP `172.30.0.10` gửi webhook, webhook `http://jenkins:8080/sonarqube-webhook/`; Quality Gate riêng (coverage mã mới ≥ 70%, 0 issue mới, trùng lặp ≤ 3%).
- [x] Viết `Jenkinsfile` declarative theo 9 bước ở mục 3 (Checkout → Test → SonarQube → Quality Gate → Build Images → Trivy → Push → Deploy → Smoke Test); `post { unsuccessful }` chỉ rollback dịch vụ đã đổi image. Đã diễn tập trên máy cá nhân.
- [ ] Job Pipeline from SCM: repo `<github-user>/NT548-DevOps-Labs`, nhánh `lab2-cau3`, Script Path `lab2/cau3/Jenkinsfile`; trigger `GitHub hook trigger for GITScm polling` (hoặc Poll SCM).

### Giai đoạn 4 – Kiểm thử pipeline và minh chứng (1 ngày)

TC1, TC3–TC7 đã diễn tập trên máy cá nhân; TC2 mới kiểm tra phần cập nhật phiên bản, chưa kiểm tra tự kích hoạt bằng webhook. Tất cả phải chạy lại trên EC2 để lấy minh chứng chính thức.

| ID | Kịch bản | Kết quả mong đợi |
| --- | --- | --- |
| TC1 | Chạy pipeline lần đầu | Tất cả stage xanh, 2 image tag mới trên Docker Hub, Pod chạy trên K8s |
| TC2 | Sửa mã (ví dụ đổi `APP_VERSION`/thêm field) rồi push | Webhook (hoặc Poll SCM) tự kích hoạt, image tag mới, rollout cập nhật, `/health` trả phiên bản mới |
| TC3 | Cố ý làm test thất bại | Dừng ở stage Test, không build/push/deploy |
| TC4 | Thêm ít nhất 20 dòng mã không có test (SonarQube bỏ qua coverage khi thay đổi quá nhỏ) | Quality Gate FAILED, pipeline dừng trước build image |
| TC5 | Deploy image lỗi (ví dụ probe sai) | `rollout status` hết thời gian, pipeline FAILED, `rollout undo` về bản cũ |
| TC6 | Trivy (tùy chọn) | Báo cáo lỗ hổng HIGH/CRITICAL của image |
| TC7 | Giao tiếp dịch vụ sau deploy | Smoke test tạo đơn hàng qua order-service thành công; xóa 1 Pod vẫn phục vụ |

Chỉ ghi vào tài liệu kết quả những kịch bản đã chạy thật và có ảnh/log; kịch bản nào không làm thì bỏ khỏi báo cáo.

### Giai đoạn 5 – Tài liệu và bàn giao (1 ngày)

- [x] Sơ đồ CI/CD (`evidence/hinh_3_01_cicd_diagram.png`).
- [x] `README.md`: yêu cầu công cụ, dựng môi trường, cấu hình credentials, chạy pipeline, kiểm tra kết quả, dọn tài nguyên (xóa stack CloudFormation – gồm EC2, Elastic IP, Security Group; xóa webhook; xóa tag Docker Hub nếu cần).
- [x] `evidence/README.md`: danh sách ảnh/log theo mục 6 (còn chờ ảnh thật).
- [ ] Cập nhật bảng "Các phần đã có" trong `lab2/README.md` (khi có kết quả chạy thật).
- [ ] Gửi Người 2 nội dung báo cáo Câu 3 (mục 3.1 Ứng dụng & Docker, 3.2 Kubernetes, 3.3 Jenkins pipeline, 3.4 SonarQube, 3.5 Trivy, 3.6 Kiểm thử).
- [ ] Mở Pull Request `lab2-cau3` → `main`.

## 6. Minh chứng cần thu thập

| Ảnh/log | Nội dung |
| --- | --- |
| `hinh_3_01` | Sơ đồ CI/CD |
| `hinh_3_02` | Test và coverage chạy cục bộ |
| `hinh_3_03` | Docker Compose chạy 2 dịch vụ, gọi API thành công |
| `hinh_3_04` | Stack EC2 và node k3s Ready |
| `hinh_3_05` | Cấu hình Jenkins: credentials (đã che), job, SonarQube server |
| `hinh_3_06` | Stage view pipeline xanh lần đầu |
| `hinh_3_07` | SonarQube dashboard + Quality Gate PASSED |
| `hinh_3_08` | Docker Hub hiển thị tag image |
| `hinh_3_09` | `kubectl get all -n demo-app`, rollout status |
| `hinh_3_10` | Gọi ứng dụng sau deploy (order → product) |
| `hinh_3_11` | Sửa mã → build mới → tag mới → `/health` phiên bản mới |
| `hinh_3_12` | Pipeline dừng khi test/Quality Gate thất bại |
| `hinh_3_13` | Báo cáo Trivy (nếu làm) |
| `logs/` | Console output Jenkins của các lần chạy chính |

## 7. Phối hợp

- **Người 1:** EC2 của Câu 3 tạo bằng stack riêng, không sửa `lab1/`; báo Người 1 account/region đang dùng để tránh trùng tên và theo dõi chi phí; nhờ hỗ trợ kiểm thử/minh chứng khi cần.
- **Chủ repo nhóm:** review và merge Pull Request `lab2-cau3`.
- **Người 2:** nhận nội dung báo cáo Câu 3 và ảnh minh chứng; thống nhất định dạng.

## 8. Rủi ro và cách xử lý

| Rủi ro | Cách xử lý |
| --- | --- |
| Chi phí EC2 chạy liên tục | Stop instance khi không làm (Elastic IP giữ nguyên địa chỉ webhook); xóa stack ngay khi đã đủ minh chứng |
| Thiếu RAM/đĩa | `t3.large` 8 GB thêm 4 GB swap, giới hạn bộ nhớ Jenkins 1 GB, EBS 40 GB; pipeline xóa image cục bộ của build sau khi push |
| Phiên bản công cụ đổi hành vi | Cố định SonarQube 26.12 và Trivy 0.77.0; SonarQube bản mới chặn webhook nội bộ nên Jenkins có IP cố định để khai báo cho phép |
| SonarQube không khởi động (`vm.max_map_count`) | Đặt sysctl trong user data |
| Jenkins container không truy cập được k3s | kubeconfig trỏ IP private của EC2, k3s có `--tls-san` IP đó |
| Mở cổng quá rộng | Chỉ mở cho IP của bạn và dải webhook GitHub; không mở 6443; cập nhật SG khi đổi mạng |
| Docker-out-of-Docker: quyền `docker.sock` | Container Jenkins chạy với `group_add` = GID nhóm docker của EC2 (`DOCKER_GID` trong `ci/.env`) |
| Lộ token/kubeconfig | Chỉ dùng Jenkins Credentials, file `*.example`, kiểm tra `git diff` trước commit |
| Đổi dòng CRLF làm hỏng script shell/Jenkinsfile | `.gitattributes` có `*.sh`, `Jenkinsfile`, `Dockerfile` với `eol=lf` |
