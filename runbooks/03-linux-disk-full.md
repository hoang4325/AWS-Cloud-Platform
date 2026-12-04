# Runbook 03: Đầy ổ đĩa Linux (>80%) trên EC2 Edge & Bẫy Unlinked Open Files

## 1. Incident Summary & Severity
- **Severity**: P1 / Critical (Nguy cơ Nginx không thể ghi access/error log, cache hoặc tạm dừng hoạt động nếu chạm `100%`).
- **Triệu chứng**: Dung lượng phân vùng gốc `/` trên EC2 Edge (`10.0.1.43`) tăng vọt lên `90%` (`17G / 19G`); Prometheus kích hoạt cảnh báo `EdgeDiskAlmostFull` ở trạng thái `FIRING`.

## 2. Detection & Evidence
- **Prometheus Alert (`/api/v1/alerts`)**:
  ```text
  EdgeDiskAlmostFull state=firing {'description': 'O dia goc (/) tren ec2-edge-proxy dang day 89.0%.', 'summary': 'EC2 Edge disk usage vuot nguong 80%'}
  ```
- **Kiểm tra hệ thống trên EC2 Edge qua AWS SSM**:
  ```text
  Filesystem      Size  Used Avail Use% Mounted on
  /dev/root        19G   17G  2.1G  90% /

  Filesystem      Inodes IUsed   IFree IUse% Mounted on
  /dev/root      2490368 92621 2397747    4% /

  15G	/tmp
  1.8G	/usr
  590M	/var
  ```

## 3. Diagnostic Flow
1. Chạy `df -h /` -> xác nhận `/dev/root` đang sử dụng `90%` (`17G/19G`).
2. Chạy `df -i /` -> `IUse%` chỉ `4%`, loại trừ kịch bản cạn kiệt Inode do quá nhiều file nhỏ.
3. Chạy `du -xh --max-depth=1 / | sort -hr | head -n 8` -> xác định thư mục `/tmp` đang chiếm `15G` (chứa file `/tmp/rogue-log.dump` `14G`).
4. Chạy `lsof +L1` -> kiểm tra bẫy kinh điển: file log đã bị `rm` nhưng tiến trình (như Nginx) vẫn đang giữ file descriptor mở (unlinked open file) khiến dung lượng không được giải phóng.

## 4. Root Cause
File `/tmp/rogue-log.dump` dung lượng `14G` chiếm dụng không gian đĩa, đẩy mức sử dụng phân vùng `/` từ `13%` lên `90%`, vượt ngưỡng cảnh báo `80%` của rule `EdgeDiskAlmostFull`.

## 5. Remediation & Preventive Actions
- **Remediation**: Xóa file `rm -f /tmp/rogue-log.dump` và xác nhận `df -h /` trở về `13%` (`2.4G / 19G`). (Nếu là file log đang bị Nginx giữ descriptor sau `rm`, gửi tín hiệu `kill -USR1 $(cat /var/run/nginx.pid)` để Nginx mở lại file log mới và giải phóng dung lượng).
- **Preventive Actions**:
  - Đã cấu hình `logrotate` hằng ngày (`rotate 7`, `compress`, `postrotate` gửi `USR1` tới Nginx) trong role [linux-hardening](file:///c:/Users/Legion%205/Documents/tech/ansible/roles/linux-hardening/tasks/main.yml).
  - Duy trì luồng scrape `edge-node-exporter` (`10.0.1.43:9100`) về Prometheus trên EKS cùng rule `EdgeDiskAlmostFull` (`> 80%` trong `30s`).
