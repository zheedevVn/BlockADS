# BlockADS iOS

Ứng dụng chặn quảng cáo Safari, lọc DNS mã hóa (DoH/DoT) và quản lý cấu hình **Free / Pro** cho iPhone & iPad, kết nối trực tiếp với máy chủ **`https://dnsads.vercel.app`**.

---

## Kiến trúc hệ thống

```mermaid
flowchart LR
    subgraph Client["iPhone / iPad"]
        APP["App BlockADS iOS\n(BlockADS.ipa)"]
        SAFARI["Safari + Cài đặt iOS\n(.mobileconfig)"]
    end

    subgraph Server["Vercel Cloud (dnsads.vercel.app)"]
        AUTH["Xác thực & Gói Free / Pro\n(Quản lý khách hàng)"]
        DNSAPI["API Cấu hình DNS\n(/api/ios/dns-config)"]
        MC["Trình tạo Hồ sơ Apple\n(/api/mobileconfig/:id)"]
    end

    subgraph Admin["Quản trị viên (HO DUC MINH)"]
        DASH["Admin Portal\n(/admin/)"]
    end

    APP <-->|"HTTPS + Bearer Token"| AUTH
    APP <-->|"Tải DNS theo gói Free/Pro"| DNSAPI
    SAFARI -->|"Tải & cài DNS toàn hệ thống"| MC
    DASH -->|"Cập nhật DNS, Duyệt Pro, Quản lý KH"| Server
```

---

## Tính năng chính

- **Phân quyền Free / Pro từ Server:** Tính năng và danh sách máy chủ DNS DoH/DoT được quyết định trực tiếp từ `dnsads.vercel.app` (tài khoản Free dùng DNS tiêu chuẩn; tài khoản Pro mở khóa toàn bộ DNS VIP tốc độ cao).
- **Cài đặt nhanh qua App hoặc Safari (`.mobileconfig`):** Hỗ trợ đồng bộ cấu hình trực tiếp trong app **BlockADS** hoặc tải hồ sơ `.mobileconfig` cài qua Safari.
- **Chặn quảng cáo & Bảo mật:** Chặn quảng cáo Safari, chống theo dõi, chặn quảng cáo ứng dụng qua DNS Tunnel (DoH / DoT / DNSCrypt).
- **Thông tin tác giả trong App:** Hiển thị bản quyền và tác giả **HO DUC MINH** tại mục *Giới thiệu (About)*.

---

## Cấu trúc dự án

| Thành phần | Mô tả |
|---|---|
| `BlockADS.xcworkspace` | Xcode Workspace chính (`Scheme: BlockADS`) |
| `BlockADSExtension/BlockADS.xcodeproj` | Project ứng dụng chính & các Extension |
| `BlockADSExtension/AdguardApp/` | Giao diện & logic ứng dụng **BlockADS** (Swift / UIKit) |
| `BlockADSExtension/Tunnel/` | Network Extension lọc DNS toàn hệ thống (DoH / DoT / DNSCrypt) |
| `BlockADSExtension/SafariWebExtension/` | Tiện ích chặn nội dung & quảng cáo trên Safari |
| `BlockADSSDK/BlockADSSDK.xcodeproj` | SDK lõi xử lý quy tắc lọc Safari & DNS |
| `.github/workflows/build-blockads-ipa.yml` | Workflow GitHub Actions tự động đóng gói `BlockADS.ipa` trên `macos-15` |

---

## API & Đồng bộ Web Portal (`dnsads.vercel.app`)

- `GET /` — Trang chủ tải cấu hình DNS & hướng dẫn cài đặt
- `GET /admin/` — Admin Portal quản lý DNS, khách hàng & gói Free/Pro
- `GET /api/mobileconfig/:id` — Tải hồ sơ `.mobileconfig` với `ServerURL` mã hóa Hex (`/d/<hex>`)
- `GET /api/mobileconfig/:id?format=hex` — Xuất chuỗi cấu hình `.mobileconfig` dạng Hex
- `POST /api/verify-dns` — Xác minh trạng thái chặn quảng cáo DNS từ ứng dụng & web

---

## Build `BlockADS.ipa` trên GitHub Actions

1. Đẩy mã nguồn lên nhánh `main` của repository GitHub.
2. Workflow **Build BlockADS IPA** (`.github/workflows/build-blockads-ipa.yml`) tự động chạy trên runner `macos-15`.
3. Tải artifact **`BlockADS-IPA`** chứa file `BlockADS.ipa` (unsigned) để cài đặt qua **AltStore** / **SideStore** / **TrollStore** hoặc ký lại bằng chứng chỉ Apple Developer.

---

## Tác giả

- **Tác giả:** **HO DUC MINH**
- **Hệ thống quản lý & DNS:** `https://dnsads.vercel.app`
