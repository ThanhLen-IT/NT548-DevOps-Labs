# Hướng dẫn thực hiện Lab 2 Câu 3 từng bước

Làm lần lượt từ Bước 1. Mỗi bước ghi rõ làm ở đâu, kết quả phải thấy và ảnh cần chụp. Ước tính 3–4 giờ, trong đó EC2 chạy khoảng 2–3 giờ (`t3.large` khoảng 0,1 USD/giờ, trừ vào ngân sách Learner Lab).

Ký hiệu cần thay: `<PublicIP>` là IP của EC2, `<dockerhub-user>` là username Docker Hub. Repo GitHub đã điền sẵn tài khoản `duy1504`.

**Quy tắc chụp ảnh:** lưu vào `lab2/cau3/evidence/` đúng tên file ghi ở từng bước. Một hình cần nhiều ảnh thì thêm `_a`, `_b`, ví dụ `hinh_3_05_jenkins_config_a.png`. Không để lộ token, mật khẩu, Access Key.

---

## Phần A. Làm trên máy bạn, chưa tốn tiền

### Bước 1. Chụp test và Docker Compose

Bật Docker Desktop, mở **Git Bash**:

```bash
cd /c/Teo/NT548-DevOps-Labs/lab2/cau3/app/order-service
npm ci && npm test
```

Phải thấy `pass 21`, `fail 0`, coverage 100%. Làm tương tự với `../product-service` (`pass 10`).
📷 `hinh_3_02_test_coverage.png` (hai ảnh `_a`, `_b`).

```bash
cd /c/Teo/NT548-DevOps-Labs/lab2/cau3
docker compose up -d --build --wait
docker compose ps
bash scripts/smoke-test.sh http://localhost:3002
```

Phải thấy hai container `healthy` và dòng `SMOKE TEST: THÀNH CÔNG`.
📷 `hinh_3_03_docker_compose.png`. Chụp xong chạy `docker compose down`.

### Bước 2. Docker Hub

1. Đăng nhập <https://hub.docker.com> → *Repositories* → *Create repository* → tên `product-service`, chọn **Public**. Làm lại với `order-service`.
2. *Account settings* → *Personal access tokens* → *Generate new token* → quyền **Read & Write** → chép token, cất vào trình quản lý mật khẩu. Token chỉ hiện một lần.

### Bước 3. Tạo repo GitHub của bạn

Jenkins sẽ chạy với repo trên tài khoản của bạn. Bạn là chủ repo nên tự tạo được webhook, và commit thử không làm rối repo nhóm. Mã hoàn chỉnh được đưa về repo nhóm ở Bước 17.

1. Đăng nhập GitHub của bạn → *New repository* → tên `NT548-DevOps-Labs`, chọn **Private** vì có mã của cả nhóm. **Không** tích README, .gitignore hay license.
2. Ảnh đại diện → *Settings* → *Developer settings* → *Personal access tokens* → **Fine-grained tokens** → *Generate new token*:
   - Hạn 7–30 ngày.
   - *Only select repositories* → chọn đúng repo vừa tạo.
   - *Permissions* → *Repository permissions* → *Contents* = **Read-only**.
3. Tạo và cất token. EC2 và Jenkins dùng token này để lấy mã; token không sửa được gì trong repo.

### Bước 4. Đưa mã lên GitHub

EC2 lấy mã từ GitHub nên phải có bước này trước. Trong Git Bash:

```bash
cd /c/Teo/NT548-DevOps-Labs
git branch --show-current            # phải là lab2-cau3
git add lab2/cau3 lab2/README.md .gitignore .gitattributes
git status                           # xem lại danh sách trước khi commit
```

Phần *Changes to be committed* chỉ được có `lab2/cau3/...`, `lab2/README.md`, `.gitignore`, `.gitattributes`; **không** có `.env`, `node_modules`, file `.pem`. Đúng thì chạy tiếp:

```bash
git commit -m "feat(lab2): add microservices CI/CD with Jenkins, k3s and SonarQube (cau 3)"
git fetch origin
git merge --no-edit origin/main
git remote add canhan https://github.com/duy1504/NT548-DevOps-Labs.git
git push -u canhan lab2-cau3
```

Mở repo **của bạn** trên GitHub, phải thấy nhánh `lab2-cau3` và thư mục `lab2/cau3`.

Từ giờ `origin` là repo nhóm, `canhan` là repo của bạn. Nhờ `-u`, lệnh `git push` ở các bước sau tự đẩy lên repo của bạn. Chỉ đẩy nhánh `lab2-cau3`, không đẩy `main`, để không kích hoạt workflow của Câu 1.

### Bước 5. Mở Learner Lab và lấy key

Hướng dẫn này dùng **AWS Academy Learner Lab**. Mục *AWS Details* và *Readme* trong lab là nơi ghi giới hạn chính xác của lớp bạn; nếu khác với dưới đây thì theo Readme.

1. Vào AWS Academy → khóa học → *Modules* → *Learner Lab* → **Start Lab**. Chờ chấm tròn cạnh chữ *AWS* chuyển xanh, rồi bấm chữ **AWS** để mở Console.
2. Góc phải trên Console chọn **US East (N. Virginia) us-east-1**. Mọi bước sau đều ở vùng này.
3. Trong trang lab: *AWS Details* → *SSH key* → **Download PEM**. File thường tên `labsuser.pem`, ứng với key pair `vockey` có sẵn. Chuyển file vào `C:\Users\ZenBook\.ssh\`, không để trong thư mục repo.
4. *VPC* → *Your VPCs*: phải có một VPC với *Default VPC* = **Yes**.
5. Mở <https://checkip.amazonaws.com>, ghi lại IP của bạn.

Lưu ý khi dùng Learner Lab:

- **Hết giờ phiên thì EC2 bị dừng**, không mất dữ liệu. Bấm *Start Lab* lại là máy chạy tiếp, IP giữ nguyên nhờ Elastic IP; chờ khoảng 3–5 phút cho Jenkins và SonarQube lên. Xem đồng hồ phiên trước khi chạy pipeline, gần hết thì bấm *Start Lab* để gia hạn.
- **Không để vượt ngân sách.** Vượt thì tài khoản bị khóa và mất hết tài nguyên. Số tiền hiển thị có thể trễ vài giờ.
- Không bấm **Reset**: nút này xóa toàn bộ tài nguyên trong lab.

---

## Phần B. Dựng máy chủ, bắt đầu tốn tiền

### Bước 6. Tạo EC2

1. *CloudFormation* → *Create stack* → *With new resources* → *Upload a template file* → chọn `lab2/cau3/ci/ec2/ci-server.yaml`.
2. Tên stack `nt548-lab2-cau3-ci`. `AllowedCidr` = `<IP của bạn>/32`; `KeyName` = `vockey`; còn lại giữ mặc định (`InstanceType` = `t3.large`). Không chọn máy lớn hơn, Learner Lab không cho phép.
3. *Next* đến hết → *Submit*. Chờ `CREATE_COMPLETE` (vài phút).
4. Tab *Outputs*: chép `PublicIP` và các URL.

📷 `hinh_3_04_ec2_k3s_a.png`: stack `CREATE_COMPLETE` và tab *Outputs*.

Nếu `CREATE_FAILED`, xem cột *Status reason* ở tab *Events*. Nếu có chữ *not authorized* hoặc *explicit deny* thì đó là giới hạn của Learner Lab: kiểm tra lại vùng `us-east-1` và `t3.large`, sau đó xóa stack rồi tạo lại.

### Bước 7. Vào EC2 và kiểm tra

```bash
ssh -i /c/Users/ZenBook/.ssh/labsuser.pem ubuntu@<PublicIP>
```

Gõ `yes` ở lần đầu. Nếu báo *UNPROTECTED PRIVATE KEY FILE*, mở PowerShell trên máy bạn rồi thử lại:

```powershell
icacls "$HOME\.ssh\labsuser.pem" /inheritance:r /grant:r "$($env:USERNAME):(R)"
```

Trên EC2, đợi 5–8 phút sau khi tạo rồi chạy:

```bash
ls /opt/ci/READY        # có file này là cài xong; chưa có thì chờ thêm
kubectl get nodes       # phải là Ready
docker ps               # nếu "permission denied": gõ exit rồi SSH lại
```

📷 `hinh_3_04_ec2_k3s_b.png`: kết quả `kubectl get nodes`.

### Bước 8. Chạy Jenkins và SonarQube

Trên EC2. Khi clone, nhập username GitHub; ở ô password dán **token GitHub** (màn hình không hiện ký tự là bình thường):

```bash
git clone -b lab2-cau3 https://github.com/duy1504/NT548-DevOps-Labs.git
cd NT548-DevOps-Labs/lab2/cau3/ci
cp .env.example .env
sed -i "s/^DOCKER_GID=.*/DOCKER_GID=$(getent group docker | cut -d: -f3)/" .env
sed -i "s/^SONAR_DB_PASSWORD=.*/SONAR_DB_PASSWORD=$(openssl rand -hex 16)/" .env
docker compose -f docker-compose.ci.yml up -d --build
docker compose -f docker-compose.ci.yml ps
```

Lần đầu mất vài phút. Phải thấy 3 container `Up`. Kiểm tra Jenkins dùng được Docker và Kubernetes:

```bash
docker exec jenkins docker ps
docker exec jenkins kubectl get nodes
```

Cả hai lệnh phải trả kết quả, không báo lỗi.

### Bước 9. Cấu hình SonarQube

Mở `http://<PublicIP>:9000`, đăng nhập `admin` / `admin`, đổi mật khẩu.

1. **Project:** *Create a local project* → tên và key đều là `nt548-lab2-cau3`, nhánh `main` → *Use the global setting* → tạo. Không cần làm phần hướng dẫn phân tích hiện ra sau đó.
2. **Quality Gate:** *Quality Gates* → *Create* → `NT548 Gate` → sửa điều kiện Coverage từ 80 thành **70**, giữ các điều kiện khác. Vào project → *Project Settings* → *Quality Gate* → chọn `NT548 Gate`.
3. **Cho phép Jenkins nhận webhook:** *Administration* → *Configuration* → *General Settings* → *Security* → *Webhooks* → *Allowed addresses* → thêm `172.30.0.10` → *Save*. **Bỏ bước này thì pipeline treo ở Quality Gate.**
4. **Webhook:** *Administration* → *Configuration* → *Webhooks* → *Create*: tên `jenkins`, URL `http://jenkins:8080/sonarqube-webhook/` (có dấu `/` cuối).
5. **Token:** ảnh đại diện → *My Account* → *Security* → loại *Global Analysis Token* → *Generate* → chép token.

### Bước 10. Cấu hình Jenkins

Lấy mật khẩu lần đầu, trên EC2: `docker exec jenkins cat /var/jenkins_home/secrets/initialAdminPassword`

Mở `http://<PublicIP>:8080`, dán mật khẩu → *Select plugins to install* → bấm **None** → *Install* → tạo tài khoản admin → giữ nguyên Jenkins URL.

**10.1. Credentials.** *Manage Jenkins* → *Credentials* → *(global)* → *Add Credentials*, tạo 4 mục. Cột ID phải gõ đúng từng ký tự:

| ID | Loại (Kind) | Nội dung |
| --- | --- | --- |
| `dockerhub-creds` | Username with password | `<dockerhub-user>` / token Docker Hub |
| `github-creds` | Username with password | Username GitHub / token GitHub |
| `sonar-token` | Secret text | Token SonarQube ở Bước 9 |
| `app-internal-api-key` | Secret text | Chuỗi tạo bằng `openssl rand -hex 16` trên EC2 |

📷 `hinh_3_05_jenkins_config_a.png`: danh sách 4 credentials (Jenkins đã tự che giá trị).

**10.2. System.** *Manage Jenkins* → *System*:
- *Global properties* → tích *Environment variables* → *Add*: `DOCKERHUB_USER` = `<dockerhub-user>`.
- *SonarQube servers* → *Add SonarQube*: Name `SonarQube`, URL `http://sonarqube:9000`, token `sonar-token` → *Save*.

📷 `hinh_3_05_jenkins_config_b.png`: phần SonarQube servers.

**10.3. Tools.** *Manage Jenkins* → *Tools* → *SonarQube Scanner installations* → *Add*: Name `SonarScanner`, **bỏ tích** *Install automatically*, điền *SONAR_RUNNER_HOME* = `/opt/sonar-scanner` → *Save*. Công cụ đã cài sẵn trong image Jenkins; không dùng cài tự động vì ngày 14/12/2026 danh mục tải của Jenkins bị thiếu chữ ký nên Jenkins từ chối (`Invalid tool ID`).

**10.4. Job.** *New Item* → tên `nt548-lab2-cau3` → *Pipeline* → *OK*. Kéo xuống mục *Pipeline*:
- *Definition*: *Pipeline script from SCM*; *SCM*: *Git*.
- *Repository URL*: `https://github.com/duy1504/NT548-DevOps-Labs.git`; *Credentials*: `github-creds`.
- *Branch Specifier*: `*/lab2-cau3`.
- *Script Path*: `lab2/cau3/Jenkinsfile` → *Save*.

📷 `hinh_3_05_jenkins_config_c.png`: phần Pipeline của job.

### Bước 11. Tự động chạy khi push

**Webhook.** Repo của bạn trên GitHub → *Settings* → *Webhooks* → *Add webhook*: URL `http://<PublicIP>:8080/github-webhook/`, Content type `application/json`, *Just the push event*. Vào lại webhook, tab *Recent Deliveries* phải có dấu tích xanh.

**Dự phòng – Poll SCM**, chỉ dùng khi webhook không chạy được. Trên máy bạn, sửa `lab2/cau3/Jenkinsfile`: đổi `githubPush()` thành `pollSCM('H/2 * * * *')`, rồi commit và push. Jenkins tự kiểm tra thay đổi 2 phút một lần. Trong báo cáo phải ghi đúng cách đã dùng.

---

## Phần C. Chạy và lấy minh chứng

### Bước 12. Chạy pipeline lần đầu

Vào job → *Build Now*. Lần đầu có thể mất 10–20 phút vì máy chỉ có 2 vCPU. Cả 9 stage phải xanh.

| Ảnh | Chụp ở đâu |
| --- | --- |
| 📷 `hinh_3_06_pipeline_success.png` | Trang job, *Stage View* |
| 📷 `hinh_3_07_sonarqube_dashboard.png` | SonarQube → project, thấy *Passed* và coverage |
| 📷 `hinh_3_08_dockerhub_tags.png` | Docker Hub → tab *Tags* của hai repo |
| 📷 `hinh_3_13_trivy_report.png` | Bấm vào build → *Artifacts* → `trivy-order-service.txt` |

Trên EC2:

```bash
kubectl -n demo-app get deploy,pods,svc -o wide
kubectl -n demo-app rollout history deployment/order-service
```

📷 `hinh_3_09_kubectl_pods.png`

Trên máy bạn (Git Bash):

```bash
curl http://<PublicIP>:30080/health
curl -X POST http://<PublicIP>:30080/orders -H 'Content-Type: application/json' -d '{"productId":"p1","quantity":2}'
```

Lệnh thứ hai phải trả `"total":1700000`. 📷 `hinh_3_10_app_working.png`

Lưu log: bấm vào build → *Console Output* → *View as plain text* → lưu thành `evidence/logs/pipeline_first_run.log`.

**Stage nào đỏ** thì bấm vào stage đó xem log, đối chiếu bảng *Lỗi thường gặp* trong [README.md](README.md) mục 8.

### Bước 13. Sửa mã để ra phiên bản mới

Đây là minh chứng quan trọng nhất của CI/CD. Trên máy bạn, mở `app/product-service/src/products.js`, thêm dòng này sau sản phẩm `p3`:

```js
  Object.freeze({ id: 'p4', name: 'Màn hình', price: 3500000, stock: 5 }),
```

```bash
cd /c/Teo/NT548-DevOps-Labs
git add lab2/cau3/app/product-service/src/products.js
git commit -m "feat(lab2-cau3): add product p4"
git push
```

**Không bấm Build Now**; Jenkins phải tự chạy. Xong thì gọi:

```bash
curl http://<PublicIP>:30080/health
curl -X POST http://<PublicIP>:30080/orders -H 'Content-Type: application/json' -d '{"productId":"p4","quantity":1}'
```

`/health` phải trả `version` mới, đơn `p4` phải trả `"total":3500000`.
📷 `hinh_3_11_new_version.png`: `_a` là build tự chạy (thấy *Started by GitHub push* hoặc *Started by an SCM change*), `_b` là kết quả hai lệnh trên. Lưu log thành `pipeline_update.log`.

### Bước 14. Cố ý làm hỏng test

Mở `app/order-service/test/app.test.js`, đổi `assert.equal(order.total, 2550000);` thành `assert.equal(order.total, 1);`

```bash
git add lab2/cau3/app/order-service/test/app.test.js
git commit -m "test(lab2-cau3): break a test on purpose"
git push
```

Pipeline phải đỏ ở stage *Test*, các stage sau bị bỏ qua. Gọi lại `/health`: `version` vẫn là bản của Bước 13.
📷 `hinh_3_12_pipeline_fail.png` (`_a` Stage View, `_b` kết quả `/health`). Lưu log thành `pipeline_fail.log`.

Trả lại như cũ, pipeline phải xanh:

```bash
git revert --no-edit HEAD
git push
```

### Bước 15. Kiểm tra đủ ảnh rồi xóa tài nguyên

**Đếm lại ảnh `hinh_3_02` đến `hinh_3_13` và 3 file log trước khi xóa**, vì xóa xong là mất hết dữ liệu Jenkins và SonarQube.

1. *CloudFormation* → stack `nt548-lab2-cau3-ci` → *Delete*. Chờ xóa xong.
2. *EC2* (us-east-1): không còn instance đang chạy, *Elastic IPs* trống, *Volumes* không còn ổ của bài.
3. GitHub của bạn: xóa webhook và token. Docker Hub: thu hồi token, **giữ** hai repo để thầy xem image.

Chưa làm xong trong ngày: bấm *End Lab*, EC2 tự dừng. Hôm sau *Start Lab*, nếu máy chưa chạy thì vào EC2 → *Start instance*; IP không đổi. Nếu IP mạng nhà bạn đổi thì *Update* stack với `AllowedCidr` mới. Khi dừng vẫn tốn phí ổ đĩa và Elastic IP.

---

## Phần D. Báo cáo

### Bước 16. Hoàn thiện báo cáo Word

Mở bản nháp [docs/BaoCao_Lab2_NT548_Cau3_NHAP.docx](docs/BaoCao_Lab2_NT548_Cau3_NHAP.docx). Nội dung kỹ thuật đã viết sẵn, bạn làm 4 việc:

1. Chèn ảnh vào các khung tô vàng, đúng tên file ghi trong khung.
2. Điền các ô tô vàng: ngày chạy, tag image, coverage, thời gian. Lấy số từ ảnh và log, không chép số diễn tập.
3. Kịch bản nào không chạy thì xóa cả đoạn, không để trống.
4. Xóa khung ghi chú đầu file, tìm lại xem còn chỗ nào tô vàng không.

### Bước 17. Cập nhật repo và mở Pull Request

1. `README.md` mục 9.1: ghi ngày chạy và kết quả trên AWS. `evidence/README.md`: đánh dấu ảnh đã có. `lab2/README.md`: đổi trạng thái Câu 3.
2. Đưa mã về repo nhóm và mở Pull Request `lab2-cau3` → `main`:

```bash
git add lab2/cau3 lab2/README.md
git status                           # kiểm tra không có file bí mật
git commit -m "docs(lab2-cau3): add evidence and results"
git fetch origin
git merge --no-edit origin/main                # lấy phần mới của nhóm
git push                             # repo của bạn
git push origin lab2-cau3            # repo nhóm
```

Nếu lệnh cuối báo 403, nhờ Lên thêm tài khoản của bạn làm *Collaborator* có quyền ghi. Sau đó mở Pull Request trên **repo nhóm**.

3. Gửi Trần Anh Duy (người tổng hợp báo cáo Lab 2): file Word Câu 3, link Pull Request, và thư mục `evidence/`.

### Trình bày với thầy, khoảng 5 phút

1. Sơ đồ hình 3.1: một lần `git push` đi qua những bước nào.
2. Stage View xanh và SonarQube *Passed*.
3. Build tự chạy sau khi sửa mã, `/health` đổi phiên bản.
4. Test hỏng thì pipeline dừng, bản đang chạy không bị ảnh hưởng.

Câu hỏi dễ gặp:

| Câu hỏi | Trả lời ngắn |
| --- | --- |
| Vì sao không dùng tag `latest`? | Tag gồm số build và mã commit nên biết chính xác bản nào đang chạy và quay lại được |
| Quality Gate để làm gì? | Chặn mã không đạt chất lượng trước khi build image; ở đây yêu cầu coverage mã mới từ 70% và không có lỗi mới |
| Deploy lỗi thì sao? | `rollout status` báo lỗi, pipeline `rollout undo` đúng dịch vụ vừa đổi image |
| Hai dịch vụ gọi nhau thế nào? | `order-service` gọi `http://product-service:3001` qua Service của Kubernetes, kèm khóa lấy từ Secret |
| Mật khẩu lưu ở đâu? | Trong Jenkins Credentials và Kubernetes Secret, không có trong Git |
| Vì sao dùng k3s mà không dùng EKS? | Đủ cho bài thực hành, chạy một máy, chi phí thấp hơn; manifest là Kubernetes chuẩn |
