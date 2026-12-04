# Runbook 02: Pod OOMKilled (Exit Code 137) trên AWS EKS

## 1. Incident Summary & Severity
- **Severity**: P2 / Warning-Critical (Pod liên tục crash và restart `CrashLoopBackOff`, giảm năng lực chịu tải của Deployment).
- **Triệu chứng**: Pod mới tạo rơi vào trạng thái `OOMKilled` (`Exit Code: 137`) sau vài giây khởi động; Prometheus kích hoạt cảnh báo `PodOOMKilled`.

## 2. Detection & Evidence
- **`kubectl get pods -l app=cloud-platform-app`**:
  ```text
  NAME                                  READY   STATUS      RESTARTS      AGE
  cloud-platform-app-69f46f4484-8d5x4   0/1     OOMKilled   2 (20s ago)   26s
  ```
- **`kubectl describe pod cloud-platform-app-69f46f4484-8d5x4`**:
  ```text
  State:          Terminated
    Reason:       OOMKilled
    Exit Code:    137
  Last State:     Terminated
    Reason:       OOMKilled
    Exit Code:    137
  Limits:
    memory:  32Mi
  ```
- **Prometheus Alert (`/api/v1/alerts`)**:
  `PodOOMKilled state=pending {'summary': 'Pod cloud-platform-app-69f46f4484-8d5x4 vua bi OOMKilled (Exit Code 137)'}`

## 3. Diagnostic Flow
1. Chạy `kubectl get pods` -> phát hiện Pod mới ở trạng thái `OOMKilled`, các Pod cũ (`578649647b-*`) vẫn đang `Running` nhờ `RollingUpdate` (`maxUnavailable: 0`) bảo vệ traffic.
2. Chạy `kubectl describe pod` -> xác nhận `Reason: OOMKilled`, `Exit Code: 137` (`SIGKILL` từ Linux cgroup OOM killer) và `limits.memory` chỉ có `32Mi`.
3. Kiểm tra `kubectl top pods` trên bản ổn định -> mức RAM thực tế của FastAPI + Uvicorn + `psycopg2` + `boto3` là ~`41–58Mi`.

## 4. Root Cause
Cấu hình `resources.limits.memory: 32Mi` thấp hơn mức bộ nhớ tối thiểu (~`45–60Mi`) mà tiến trình Python/Uvicorn cần khi nạp thư viện và khởi động.

## 5. Remediation & Preventive Actions
- **Remediation**: Khôi phục ngay bằng `kubectl rollout undo deployment/cloud-platform-app` (hoặc `helm upgrade` về `256Mi`). Xác nhận `deployment "cloud-platform-app" successfully rolled out` với 2/2 Pod `Running`.
- **Preventive Actions**:
  - Giữ chuẩn `requests.memory: 128Mi` và `limits.memory: 256Mi` trong [values.yaml](file:///c:/Users/Legion%205/Documents/tech/k8s/charts/app/values.yaml).
  - Duy trì `maxUnavailable: 0` trong `RollingUpdate` và cảnh báo `PodOOMKilled` trên Prometheus (`kube-prometheus-stack`).
