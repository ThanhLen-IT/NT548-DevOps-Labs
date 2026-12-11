# Lab 2 - Câu 2: Xây dựng Pipeline CI/CD cho AWS CloudFormation

## 1. Tổng quan và Kiến trúc Triển khai

### 1.1. Mục tiêu
Xây dựng quy trình CI/CD tự động hóa toàn bộ vòng đời kiểm thử tĩnh, kiểm thử chức năng trên môi trường AWS thực tế và triển khai bộ template **AWS CloudFormation Nested Stacks** của Lab 1 (`lab1/cloudformation/main.yaml` cùng 5 module con: `vpc`, `nat-gateway`, `route-tables`, `security-groups`, `ec2`) tại vùng **`us-east-1`** (AWS Account ID: `9054-1848-5578`).

### 1.2. Xử lý giới hạn môi trường AWS Academy Learner Lab
Trong quá trình thiết lập hạ tầng CI/CD trên môi trường sandbox AWS Academy Learner Lab:
- Các tài nguyên nền tảng gồm Key Pair (`nt548-lab1-key`), S3 Bucket lưu trữ artifact (`nt548-nhom2-lab2-cfn-905418485578-us-east-1`, đã bật Versioning) và repository AWS CodeCommit (`nt548-lab2-cloudformation`) đều được khởi tạo thành công.
- Khi tạo dự án build, policy mặc định của tài khoản sandbox (`arn:aws:iam::905418485578:policy/Pvoclabs2`) chặn quyền `codebuild:CreateProject` và `codebuild:ListCuratedEnvironmentImages` với cơ chế *Explicit Deny*.

Để pipeline vận hành tự động đầu-cuối mà vẫn giữ nguyên toàn bộ chuỗi công cụ kiểm thử và triển khai của AWS CloudFormation (`cfn-lint`, `Taskcat`, `aws cloudformation package/deploy`), bộ điều phối pipeline được chuyển từ AWS CodePipeline/CodeBuild sang **GitHub Actions** (`.github/workflows/lab2-cau2-cfn-ci.yml`), xác thực tới tài khoản AWS thông qua GitHub Repository Secrets (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`).

### 1.3. Luồng hoạt động của Pipeline
Pipeline tự động kích hoạt khi có thay đổi đẩy lên nhánh `feat/lab2-cau2` hoặc `main` trong phạm vi `lab1/cloudformation/**`, `lab2/cau2/**` hoặc file workflow:

1. **Job 1 — `Validate and Functional Test (cfn-lint & Taskcat)`:**
   - **Phân tích tĩnh (`cfn-lint`):** Chạy `cfn-lint lab1/cloudformation/main.yaml lab1/cloudformation/modules/*.yaml -i W3002` để kiểm tra cú pháp, thuộc tính tài nguyên và ràng buộc tham số của toàn bộ 6 file YAML (bỏ qua cảnh báo `W3002` về đường dẫn cục bộ của `TemplateURL` do template sẽ được đóng gói lên S3 ở bước tiếp theo).
   - **Đóng gói Nested Stacks:** Thực thi `aws cloudformation package` để tải 5 template con lên S3 bucket `nt548-nhom2-lab2-cfn-905418485578-us-east-1` (`prefix: nested-templates`) và sinh file `packaged-template.yaml`.
   - **Kiểm thử chức năng (`Taskcat` v0.9.58):** Chạy `taskcat test run -i lab2/cau2/taskcat/.taskcat.yml` trên dải mạng tách biệt (`VpcCidr: 10.55.0.0/16`) tại `us-east-1` để triển khai thử nghiệm toàn bộ stack trên AWS, xác nhận trạng thái `CREATE_COMPLETE`, lưu báo cáo HTML (`taskcat-report`) và tự động dọn dẹp (`DELETE_COMPLETE`).
2. **Job 2 — `Deploy CloudFormation Stack`:**
   - Chỉ chạy khi Job 1 vượt qua toàn bộ bước kiểm thử (`needs: lint-and-test`).
   - Đọc tham số và nhãn từ `lab2/cau2/ci/stack-config.json` (`VpcCidr: 10.56.0.0/16`, `InstanceType: t3.micro`, `KeyName: nt548-lab1-key`) và thực thi `aws cloudformation deploy` với cờ `--no-fail-on-empty-changeset` để tạo mới hoặc cập nhật stack chính **`nt548-lab2-cfn-stack`**.

---

## 2. Cấu trúc Thư mục và File Cấu hình

```text
NT548-DevOps-Labs/
├── .github/
│   └── workflows/
│       └── lab2-cau2-cfn-ci.yml      # Workflow GitHub Actions điều phối CI/CD
└── lab2/
    └── cau2/
        ├── ci/
        │   ├── buildspec.yml         # Cấu hình build tham chiếu cho AWS CodeBuild
        │   └── stack-config.json     # Tham số và Tags triển khai cho stack chính
        ├── taskcat/
        │   └── .taskcat.yml          # Cấu hình kiểm thử chức năng Taskcat trên us-east-1
        ├── evidence/                 # Ảnh chụp minh chứng thực tế và danh mục mô tả
        └── README.md                 # Tài liệu báo cáo kỹ thuật Câu 2
```

- **`lab2/cau2/taskcat/.taskcat.yml`:** Cấu hình `package_lambda: false` (bỏ qua bước đóng gói Lambda bằng Docker do kiến trúc không sử dụng Lambda), trỏ `template` tới `packaged-template.yaml` và dùng dải mạng `10.55.0.0/16` để tách biệt hoàn toàn với môi trường triển khai chính.
- **`lab2/cau2/ci/stack-config.json`:** Tách biệt tham số hạ tầng (`ProjectName: nt548-lab2-cfn`, `VpcCidr: 10.56.0.0/16`, `AllowedSshCidr: 203.0.113.10/32`, `KeyName: nt548-lab1-key`, `InstanceType: t3.micro`) và bộ nhãn định danh (`Course`, `Lab`, `ManagedBy`, `Environment`).
- **`lab2/cau2/ci/buildspec.yml`:** Lưu trữ kịch bản build tương đương dành cho môi trường AWS không bị hạn chế quyền CodeBuild.

---

## 3. Kết quả Kiểm thử Pipeline

| Kịch bản kiểm thử | Thao tác thực hiện | Kết quả Pipeline | Trạng thái trên AWS |
| :--- | :--- | :--- | :--- |
| **1. Triển khai lần đầu (`CREATE_COMPLETE`)** | Đẩy workflow hoàn chỉnh lên nhánh `feat/lab2-cau2` (Run #3, commit `c151a71`, thời gian `13m 33s`). | Cả 2 job `lint-and-test` và `deploy` hoàn tất thành công (màu xanh). | Root stack `nt548-lab2-cfn-stack` cùng 5 nested stacks con (`Network`, `Nat`, `SecurityGroups`, `Routes`, `Compute`) đạt `CREATE_COMPLETE`. |
| **2. Cập nhật tự động (`UPDATE_COMPLETE`)** | Cập nhật giá trị Tag `"Environment"` từ `"Production"` sang `"Production-Updated"` trong `stack-config.json` và push lên nhánh `feat/lab2-cau2`. | Pipeline tự động kích hoạt, chạy lại kiểm thử và áp dụng CloudFormation Change Set. | Stack `nt548-lab2-cfn-stack` chuyển sang `UPDATE_COMPLETE`; các EC2 instance cập nhật nhãn mới mà không bị hủy tạo lại. |
| **3. Kiểm tra chặn lỗi (`Negative Test`)** | Cố tình cấu hình sai `VpcCidr: 10.55.1.0/16` trong `.taskcat.yml` (vi phạm `AllowedPattern: ^([0-9]{1,3}\.){2}0\.0/16$` của `main.yaml`). | `Taskcat` phát hiện lỗi tham số và dừng job `lint-and-test` (`Failure`); job `deploy` tự động bị bỏ qua (`Skipped`). | Hạ tầng hiện tại trên AWS được bảo vệ an toàn, không chịu tác động từ cấu hình lỗi. |

### Thông số hạ tầng thực tế sau triển khai (`nt548-lab2-cfn-stack`)
- **VPC & Mạng:** VPC dải `10.56.0.0/16`, Public Subnet (`10.56.1.0/24`), Private Subnet (`10.56.2.0/24`), Internet Gateway và NAT Gateway tại `us-east-1a`.
- **Public EC2 (`nt548-lab2-cfn-public-ec2`):** Instance ID `i-03d10be75b8017347`, Public IP `98.80.215.88`, Private IP `10.56.1.141` (`t3.micro`, `3/3 checks passed`).
- **Private EC2 (`nt548-lab2-cfn-private-ec2`):** Instance ID `i-05119f82437f0c62e`, Private IP `10.56.2.66` (`t3.micro`, `3/3 checks passed`).

---