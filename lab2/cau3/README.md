# Lab 2 – Câu 3: CI/CD microservices với Jenkins, Docker, Kubernetes và SonarQube

Người phụ trách: Phan Văn Duy – 24520396 (Người 4, nhóm 2, lớp NT548.R11).

> **Trạng thái (15/12/2026):** pipeline đã chạy đủ 9 stage trên AWS, tự kích hoạt bằng webhook GitHub, push image lên Docker Hub và deploy lên k3s. Kết quả ở mục 9, ảnh và log ở [evidence/](evidence/README.md). Hạ tầng AWS đã được xóa nên các địa chỉ trong minh chứng không còn truy cập được.

## 1. Tổng quan

Hai microservice Node.js 24 (Express):

| Dịch vụ | Cổng | API |
| --- | --- | --- |
| `product-service` | 3001 | `GET /health`, `GET /products`, `GET /products/:id` (cần header `x-api-key` khi có `INTERNAL_API_KEY`) |
| `order-service` | 3002 | `GET /health`, `POST /orders` – gọi `product-service` để kiểm tra sản phẩm, tồn kho và tính tiền |

`/health` trả về `version` – chính là tag image – để kiểm tra bản nào đang chạy.

Pipeline Jenkins ([Jenkinsfile](Jenkinsfile)) chạy trên một EC2 (Ubuntu 24.04, `t3.large`, vùng `us-east-1`):

```
GitHub push ──webhook──► Jenkins (container)
  1. Checkout            5. Build 2 image Docker (tag <BUILD_NUMBER>-<git sha>)
  2. Test + coverage     6. Trivy quét HIGH/CRITICAL (chỉ báo cáo)
  3. SonarQube analysis  7. Push lên Docker Hub
  4. Quality Gate        8. Deploy lên k3s (namespace demo-app), chờ rollout
                         9. Smoke test qua NodePort 30080; lỗi sau khi đã đổi image thì rollback
```

Jenkins, SonarQube và PostgreSQL chạy bằng Docker Compose; Kubernetes là k3s một node trên cùng EC2. Jenkins dùng Docker của máy chủ qua `docker.sock` và gọi k3s qua IP private.

## 2. Cấu trúc thư mục

```
lab2/cau3/
├── Jenkinsfile                  # Script Path của job: lab2/cau3/Jenkinsfile
├── sonar-project.properties     # cấu hình SonarQube scanner
├── docker-compose.yml           # chạy 2 dịch vụ trên máy cá nhân
├── app/product-service/         # src/, test/, Dockerfile
├── app/order-service/
├── k8s/                         # namespace, configmap, secret.example, 2 Deployment + Service
├── ci/ec2/ci-server.yaml        # CloudFormation: EC2 + Security Group + Elastic IP, cài Docker và k3s
├── ci/jenkins/                  # image Jenkins (docker CLI, Node 24, kubectl) + plugins.txt
├── ci/docker-compose.ci.yml     # Jenkins + SonarQube + PostgreSQL trên EC2
├── ci/.env.example              # mẫu biến môi trường cho docker-compose.ci.yml
├── scripts/smoke-test.sh        # kiểm tra ứng dụng sau khi chạy/deploy
└── evidence/                    # ảnh và log minh chứng
```

## 3. Chuẩn bị

| Thứ cần có | Ghi chú |
| --- | --- |
| Node.js 24, Docker Desktop, Git Bash | Chạy thử trên máy cá nhân |
| Tài khoản AWS, quyền tạo EC2/Security Group/Elastic IP/CloudFormation | Xác định đúng **account và region**. Với AWS Academy Learner Lab: chỉ dùng `us-east-1` hoặc `us-west-2`, máy tối đa cỡ *large* trước khi tạo stack |
| Key pair EC2 ở cùng region (Learner Lab: `vockey` ở `us-east-1`) | Không commit file `.pem` |
| Tài khoản Docker Hub + Access Token (quyền Read & Write) | Hai repo **public** `product-service`, `order-service` để k3s kéo image không cần đăng nhập |
| Repo GitHub chứa mã, do bạn làm chủ (`<github-user>/NT548-DevOps-Labs`) | Có quyền Admin để tạo webhook. Dùng repo nhóm cũng được nếu có quyền Admin |
| GitHub Personal Access Token chỉ đọc (*Fine-grained*, *Contents: Read-only*) | Repo private: EC2 và Jenkins cần token để lấy mã. Nếu repo thuộc tài khoản cá nhân khác thì phải dùng token *classic* quyền `repo` |
| Quyền Admin repo GitHub (để tạo webhook) | Không có thì dùng Poll SCM (mục 6.4) |

Chi phí: EC2 `t3.large` khoảng 0,1 USD/giờ, Elastic IP và EBS tính phí cả khi instance dừng. Kiểm tra lại bảng giá AWS và xóa stack khi xong (mục 10).

## 4. Chạy trên máy cá nhân

Test và coverage (mỗi dịch vụ):

```bash
cd lab2/cau3/app/product-service   # hoặc app/order-service
npm ci
npm test                           # coverage ghi vào coverage/lcov.info
```

Chạy hai dịch vụ bằng Docker Compose và kiểm tra (dùng Git Bash trên Windows):

```bash
cd lab2/cau3
docker compose up -d --build
bash scripts/smoke-test.sh http://localhost:3002
curl -s -X POST http://localhost:3002/orders -H 'Content-Type: application/json' \
  -d '{"productId":"p1","quantity":2}'
docker compose down
```

Kết quả mong đợi của smoke test: các dòng `PASS`, mã thoát 0. Đơn `p1` × 2 có `total` là 1 700 000.

## 5. Dựng EC2

### 5.1. Tạo stack CloudFormation

1. Lấy IP công khai của bạn (ví dụ `curl https://checkip.amazonaws.com`).
2. Kiểm tra các dải IPv4 trong `hooks` tại <https://api.github.com/meta> có khớp giá trị mặc định của `GitHubHookCidrs` không (12/12/2026: đúng 7 dải). Template cần đủ 7 giá trị; nếu GitHub thay đổi số lượng thì sửa cả danh sách `SecurityGroupIngress`.
3. AWS Console → CloudFormation (region `us-east-1`) → *Create stack* → *Upload a template file* → chọn `ci/ec2/ci-server.yaml`.
4. Tên stack: `nt548-lab2-cau3-ci`. Tham số:

| Tham số | Giá trị |
| --- | --- |
| `AllowedCidr` | `<IP của bạn>/32` |
| `GitHubHookCidrs` | giữ mặc định (hoặc theo bước 2) |
| `KeyName` | key pair ở cùng region |
| `InstanceType` | `t3.large` (tài khoản thường có thể chọn `t3.xlarge` để chạy nhanh hơn) |
| `VolumeSize` | `40` |

Hoặc dùng AWS CLI:

```bash
aws cloudformation deploy --region us-east-1 --profile <profile> \
  --stack-name nt548-lab2-cau3-ci --template-file ci/ec2/ci-server.yaml \
  --parameter-overrides AllowedCidr=<IP>/32 KeyName=<key-pair>
aws cloudformation describe-stacks --region us-east-1 --profile <profile> \
  --stack-name nt548-lab2-cau3-ci --query 'Stacks[0].Outputs'
```

Tab *Outputs* có `PublicIP`, `SSHCommand`, `JenkinsURL`, `SonarQubeURL`, `OrderServiceURL`, `GitHubWebhookURL`.

Khi đổi mạng (IP thay đổi), cập nhật stack với `AllowedCidr` mới.

### 5.2. Kiểm tra máy chủ

User data mất khoảng 3–5 phút. SSH vào máy:

```bash
ssh -i <key>.pem ubuntu@<PublicIP>
ls /opt/ci/READY                 # có file này là cài xong
sudo tail -n 30 /var/log/user-data.log
kubectl get nodes                # node ở trạng thái Ready
docker info                      # nếu báo permission denied: thoát SSH rồi vào lại
```

### 5.3. Chạy Jenkins và SonarQube

Khi `git clone` hỏi, nhập username GitHub và dùng token làm password. Không ghi token vào URL.

```bash
git clone -b lab2-cau3 https://github.com/<github-user>/NT548-DevOps-Labs.git
cd NT548-DevOps-Labs/lab2/cau3/ci
cp .env.example .env
sed -i "s/^DOCKER_GID=.*/DOCKER_GID=$(getent group docker | cut -d: -f3)/" .env
sed -i "s/^SONAR_DB_PASSWORD=.*/SONAR_DB_PASSWORD=$(openssl rand -hex 16)/" .env
docker compose -f docker-compose.ci.yml up -d --build
docker compose -f docker-compose.ci.yml ps   # 3 container Up; SonarQube cần 1–2 phút để sẵn sàng
```

File `.env` nằm trên EC2, không commit.

## 6. Cấu hình

### 6.1. SonarQube – `http://<PublicIP>:9000`

1. Đăng nhập `admin` / `admin`, đổi mật khẩu.
2. *Projects* → *Create project* → *Local project*: key và tên `nt548-lab2-cau3`.
3. *Quality Gates* → *Create* `NT548 Gate`. SonarQube tự thêm 4 điều kiện trên **New Code**: không có issue mới, Coverage ≥ 80%, Duplicated Lines ≤ 3%, 100% Security Hotspot đã xem xét. Sửa Coverage thành **70%**, giữ ba điều kiện còn lại. Vào project → *Project Settings* → *Quality Gate* → chọn `NT548 Gate`.
4. *Administration* → *Configuration* → *General Settings* → *Security* → *Webhooks* → **Allowed addresses**: thêm `172.30.0.10` (IP cố định của container Jenkins trong `docker-compose.ci.yml`). SonarQube mặc định chặn webhook tới địa chỉ nội bộ; thiếu bước này thì stage Quality Gate chờ đến hết giờ. Ô này chỉ nhận IP/CIDR, không nhận tên máy.
5. *Administration* → *Configuration* → *Webhooks* → *Create*: tên `jenkins`, URL `http://jenkins:8080/sonarqube-webhook/` (hai container cùng network Docker).
6. *My Account* → *Security* → tạo token loại *Global Analysis Token*, chép lại để dùng ở 6.2.

### 6.2. Jenkins – `http://<PublicIP>:8080`

1. Mật khẩu lần đầu: `docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword`.
2. Bước cài plugin: chọn *Select plugins to install* → *None* (plugin cần thiết đã có trong image), rồi tạo user admin.
3. *Manage Jenkins* → *Credentials* → *System* → *Global credentials* → *Add Credentials*:

| ID | Loại | Giá trị |
| --- | --- | --- |
| `dockerhub-creds` | Username with password | Username Docker Hub, password là Access Token |
| `app-internal-api-key` | Secret text | Chuỗi ngẫu nhiên, ví dụ từ `openssl rand -hex 16` |
| `sonar-token` | Secret text | Token SonarQube ở 6.1 |
| `github-creds` | Username with password | Username GitHub, password là Personal Access Token |

4. *Manage Jenkins* → *System*:
   - *Global properties* → *Environment variables*: `DOCKERHUB_USER` = username Docker Hub.
   - *SonarQube servers*: Name `SonarQube`, Server URL `http://sonarqube:9000`, token `sonar-token`.
5. *Manage Jenkins* → *Tools* → *SonarQube Scanner installations*: Name `SonarScanner`, bỏ chọn *Install automatically*, *SONAR_RUNNER_HOME* = `/opt/sonar-scanner` (đã cài sẵn trong image Jenkins).

### 6.3. Job pipeline

*New Item* → tên `nt548-lab2-cau3` → *Pipeline*:

- *Definition*: Pipeline script from SCM → Git, Repository URL `https://github.com/<github-user>/NT548-DevOps-Labs.git`, Credentials chọn `github-creds`.
- *Branch Specifier*: `*/lab2-cau3` khi thử, `*/main` sau khi merge.
- *Script Path*: `lab2/cau3/Jenkinsfile`.
- Lưu, bấm *Build Now* một lần. Lần chạy đầu cũng đăng ký trigger `githubPush()` có trong Jenkinsfile.

### 6.4. Kích hoạt tự động

GitHub repo → *Settings* → *Webhooks* → *Add webhook*: Payload URL `http://<PublicIP>:8080/github-webhook/`, Content type `application/json`, sự kiện *Just the push event*. Tab *Recent Deliveries* phải có phản hồi 200.

Không có quyền tạo webhook: trong `Jenkinsfile` đổi `githubPush()` thành `pollSCM('H/2 * * * *')`, push lên, chạy job một lần để Jenkins nhận trigger mới.

## 7. Deploy tay (tùy chọn, kiểm tra trước khi có Jenkins)

Trên máy cá nhân, build và push image với tag thử:

```bash
cd lab2/cau3
docker login -u <dockerhub-user>
DOCKERHUB_USER=<dockerhub-user> IMAGE_TAG=manual-1 APP_VERSION=manual-1 docker compose build
DOCKERHUB_USER=<dockerhub-user> IMAGE_TAG=manual-1 docker compose push
```

Trên EC2 (trong `NT548-DevOps-Labs/lab2/cau3`):

```bash
kubectl apply -f k8s/namespace.yaml -f k8s/configmap.yaml
kubectl -n demo-app create secret generic app-secret --from-literal=INTERNAL_API_KEY=$(openssl rand -hex 16)
sed "s#IMAGE_PLACEHOLDER#<dockerhub-user>/product-service:manual-1#" k8s/product-service.yaml | kubectl apply -f -
sed "s#IMAGE_PLACEHOLDER#<dockerhub-user>/order-service:manual-1#" k8s/order-service.yaml | kubectl apply -f -
kubectl -n demo-app rollout status deployment/order-service --timeout=180s
bash scripts/smoke-test.sh "http://$(hostname -I | awk '{print $1}'):30080" manual-1
```

Pipeline Jenkins sẽ ghi đè Secret và image ở lần chạy sau.

## 8. Kiểm tra kết quả pipeline

- Jenkins: *Stage View* của job, các stage đều xanh; console log có `PASS` của smoke test.
- SonarQube: project `nt548-lab2-cau3` có Quality Gate *Passed*, coverage và số liệu chất lượng.
- Trivy: file `trivy-*.txt` trong *Artifacts* của build.
- Docker Hub: hai repo có tag `<BUILD_NUMBER>-<git sha>` mới.
- Kubernetes (trên EC2):

```bash
kubectl -n demo-app get deploy,pods,svc -o wide
kubectl -n demo-app rollout history deployment/order-service
```

- Ứng dụng (từ máy có IP trong `AllowedCidr`):

```bash
curl http://<PublicIP>:30080/health
curl -X POST http://<PublicIP>:30080/orders -H 'Content-Type: application/json' -d '{"productId":"p1","quantity":1}'
```

Thử cập nhật phiên bản: sửa mã, commit, push → webhook chạy pipeline → `/health` trả `version` bằng tag mới.

### Lỗi thường gặp

| Hiện tượng | Cách xử lý |
| --- | --- |
| `permission denied ... docker.sock` trong Jenkins | `DOCKER_GID` trong `ci/.env` sai; đặt lại rồi `docker compose -f docker-compose.ci.yml up -d` |
| Container `sonarqube` thoát ngay | `sysctl vm.max_map_count` phải là 262144 (user data đã đặt; kiểm tra lại) |
| Stage Quality Gate chờ đến hết 5 phút, build `ABORTED` | Webhook SonarQube → Jenkins không tới: kiểm tra *Allowed addresses* và webhook (6.1 bước 4–5); xem `docker logs sonarqube \| grep -i webhook` |
| `docker compose up` báo trùng dải mạng `172.30.0.0/24` | Đổi `subnet`, `ipv4_address` trong `docker-compose.ci.yml` và sửa lại *Allowed addresses* cho khớp |
| `kubectl` báo connection refused trong Jenkins | Kiểm tra `/opt/ci/kube/config` trỏ IP private và được mount vào container |
| Pod `ImagePullBackOff` | Repo Docker Hub đang private hoặc sai `DOCKERHUB_USER` |
| Stage SonarQube Analysis báo `Invalid tool ID` | Jenkins không tải được SonarScanner; dùng bản cài sẵn trong image như 6.2 bước 5 |
| `docker compose ... --build` báo `Error getting update center json` | Lỗi tạm thời khi tải danh mục plugin Jenkins; chạy lại lệnh |
| Smoke test báo sai phiên bản | Pod cũ chưa thay xong; xem `kubectl -n demo-app get pods` và log rollout |

## 9. Kết quả

### 9.1. Trên AWS (14–15/12/2026)

EC2 `t3.large`, vùng `us-east-1`, tài khoản AWS Academy Learner Lab.

| Build | Cách kích hoạt | Image tag | Kết quả quan sát | Log |
| --- | --- | --- | --- | --- |
| 2 | Bấm *Build Now* | `2-7ab0d6f` | 9 stage thành công, khoảng 2 phút 35 giây; đơn `p1` × 2 có tổng tiền 1 700 000 | [pipeline_first_run.log](evidence/logs/pipeline_first_run.log) |
| 3 | Webhook GitHub, sau khi thêm sản phẩm `p4` | `3-c64c26c` | 9 stage thành công; `/health` đổi sang phiên bản mới, đặt được `p4` | [pipeline_update.log](evidence/logs/pipeline_update.log) |
| 4 | Webhook GitHub, test cố ý sửa sai | không tạo image | 1/21 test của `order-service` thất bại; dừng ở stage Test, các stage sau bị bỏ qua, ứng dụng giữ bản `3-c64c26c` | [pipeline_fail.log](evidence/logs/pipeline_fail.log) |
| 5 | Webhook GitHub, sau `git revert` | `5-872fab5` | 9 stage thành công | [pipeline_after_revert.log](evidence/logs/pipeline_after_revert.log) |

Phần sau dấu gạch ngang trong tag là mã commit tại thời điểm build. Sau đó lời mô tả của các commit trên nhánh được chỉnh sửa, nội dung mã nguồn giữ nguyên, nên mã commit trên GitHub hiện tại tương ứng như sau: `7ab0d6f` → `df3fe65`, `c64c26c` → `f14a10d`, `3ba0fc8` → `5fae7ab`, `872fab5` → `c64fccd`.

- SonarQube (build 2): Quality Gate *Passed*, 0 issue, coverage 100%, trùng lặp 0,0% trên 175 dòng mã. Build 3 và 5 cũng đạt Quality Gate.
- Trivy: 0 lỗ hổng HIGH/CRITICAL ở cả hai image của build 2, 3 và 5.
- Image: [duy1504/product-service](https://hub.docker.com/r/duy1504/product-service/tags), [duy1504/order-service](https://hub.docker.com/r/duy1504/order-service/tags).
- Quality Gate không đạt và rollback khi deploy lỗi chỉ được thử trên máy cá nhân (mục 9.2), chưa xảy ra trên AWS.

### 9.2. Trên máy cá nhân (12/12/2026)

| Kiểm tra | Kết quả quan sát | Log |
| --- | --- | --- |
| Test và coverage | 31 test đạt (10 + 21), coverage 100% | [local_test_coverage.log](evidence/logs/local_test_coverage.log) |
| Docker Compose | Hai container healthy, smoke test đạt | [local_docker_compose.log](evidence/logs/local_docker_compose.log) |
| Diễn tập pipeline Jenkins | 9 stage thành công; test lỗi và Quality Gate lỗi đều chặn deploy; deploy lỗi thì rollback | [dien_tap_local/](evidence/logs/dien_tap_local/README.md) |
| SonarQube (diễn tập) | Quality Gate đạt, coverage 100%, 0 issue, 0% trùng lặp | như trên |
| Trivy (diễn tập) | 22 lỗ hổng HIGH mỗi image, đều từ `npm` có sẵn trong image nền; sau khi bỏ npm khỏi image chạy còn 0 HIGH/CRITICAL | như trên |

Diễn tập dùng registry cục bộ thay Docker Hub và k3s trong container; điểm khác biệt ghi trong [README của log](evidence/logs/dien_tap_local/README.md).

## 10. Dọn tài nguyên

1. GitHub: xóa webhook đã tạo.
2. AWS: xóa stack `nt548-lab2-cau3-ci` (xóa EC2, ổ EBS, Elastic IP, Security Group; dữ liệu Jenkins, SonarQube và k3s mất theo):

```bash
aws cloudformation delete-stack --region us-east-1 --profile <profile> --stack-name nt548-lab2-cau3-ci
aws cloudformation wait stack-delete-complete --region us-east-1 --profile <profile> --stack-name nt548-lab2-cau3-ci
```

3. Docker Hub: thu hồi Access Token; xóa tag/repo nếu không cần giữ.
4. Máy cá nhân: `docker compose down` trong `lab2/cau3`, xóa image thử nếu cần.

Chỉ muốn tạm dừng: *Stop* instance trên EC2 Console (Elastic IP giữ nguyên nên URL webhook không đổi, nhưng vẫn tính phí EBS và Elastic IP). Sau khi *Start* lại, các container và k3s tự chạy lại.
