# Runbook 01: 504 Gateway Time-out giữa Nginx Edge và EKS Upstream

## 1. Incident Summary & Severity
- **Severity**: P1 / Critical (Người dùng nhận lỗi `504 Gateway Time-out` ở các API xử lý chậm).
- **Triệu chứng**: Request tới `GET /api/slow` trả về `HTTP/1.1 504 Gateway Time-out` sau `4.109s`, trong khi ứng dụng FastAPI trên EKS vẫn xử lý xong `200 OK` sau `3.0s`.

## 2. Detection & Evidence
- **Client `curl` output**:
  ```text
  HTTP/1.1 504 Gateway Time-out
  Server: nginx
  DNS: 0.000029s | Connect: 0.050775s | TTFB: 4.109188s | Total: 4.109223s
  ```
- **Nginx `/var/log/nginx/error.log` trên EC2 Edge (`i-05a1d45fa967dfa5f`)**:
  ```text
  2026/12/04 08:41:37 [error] 13745#13745: *327 upstream timed out (110: Connection timed out) while reading response header from upstream, client: 1.52.120.182, server: _, request: "GET /api/slow HTTP/1.1", upstream: "http://10.0.9.47:80/api/slow", host: "13.212.211.29"
  2026/12/04 08:41:39 [error] 13745#13745: *327 upstream timed out (110: Connection timed out) while reading response header from upstream, client: 1.52.120.182, server: _, request: "GET /api/slow HTTP/1.1", upstream: "http://10.0.12.19:80/api/slow", host: "13.212.211.29"
  ```

## 3. Diagnostic Flow
1. Kiểm tra thời gian `TTFB` từ `curl -w` (~`4.1s`) -> xác định không phải lỗi DNS hay TCP Connect (`0.05s`), mà bị nghẽn khi chờ response header từ upstream.
2. Kiểm tra `/var/log/nginx/error.log` qua AWS SSM -> thấy `upstream timed out (110)` trên cả 2 IP của Internal ELB (`10.0.9.47` và `10.0.12.19`, mỗi lần `2s` do cơ chế `proxy_next_upstream` retry của Nginx).
3. Kiểm tra log Pod FastAPI trên EKS/Loki -> Pod vẫn hoàn tất `GET /api/slow` với `200 OK` sau `3s`, loại trừ lỗi crash ứng dụng.

## 4. Root Cause
`proxy_read_timeout` trong `/etc/nginx/conf.d/app.conf` (`location /`) bị đặt quá thấp (`2s`), nhỏ hơn thời gian xử lý thực tế của endpoint `/api/slow` (`3s`). Nginx ngắt kết nối chờ ở mốc `2s` và retry sang node ELB thứ hai thêm `2s`, trả `504` ở `4.1s`.

## 5. Remediation & Preventive Actions
- **Remediation**: Chạy lại `ansible-playbook playbooks/edge-setup.yml` từ [app.conf.j2](file:///c:/Users/Legion%205/Documents/tech/ansible/roles/nginx-edge/templates/app.conf.j2) để khôi phục `proxy_read_timeout` chuẩn (`60s` mặc định). Xác nhận `GET /api/slow` trả `HTTP/1.1 200 OK` sau `3.107s`.
- **Preventive Actions**:
  - Quản lý cấu hình Nginx 100% qua Ansible GitOps, cấm sửa tay trực tiếp trên `/etc/nginx/conf.d/`.
  - Tách `location` riêng với `proxy_read_timeout` phù hợp cho các endpoint báo cáo/xử lý lâu và đặt `proxy_next_upstream off` cho các endpoint không idempotent.
