# CHAMPU Print — Hướng dẫn Build & Cài đặt

## Tổng quan

App in tem nhãn từng món cho quán CHAMPU, kết nối máy in Xprinter XP-365B qua LAN (TCP port 9100), khổ nhãn 50×30mm.

**Tính năng:**
- 🤖 **Accessibility Service**: Tự động phát hiện đơn hàng khi mở GrabFood/ShopeeFood/BeFood/Xanh Ngon → popup hỏi in
- 📷 **OCR fallback**: Chụp screenshot → nhận diện text → in tem
- 🖨️ **In qua LAN**: Gửi lệnh ZPL đến máy in qua TCP port 9100
- 👁️ **Preview trước khi in**: Xem tem trên màn hình để xác nhận
- ⚙️ **Cài đặt linh hoạt**: Nhập IP máy in, test kết nối

---

## Yêu cầu môi trường build

| Tool | Phiên bản |
|------|-----------|
| Flutter SDK | ≥ 3.0.0 |
| Android Studio / SDK | API 21+ |
| Dart | ≥ 3.0.0 |
| JDK | 11 hoặc 17 |

---

## Cài đặt & Build

### Bước 1: Cài Flutter SDK
```bash
# macOS/Linux
git clone https://github.com/flutter/flutter.git -b stable
export PATH="$PATH:`pwd`/flutter/bin"

# Windows: Tải từ https://flutter.dev/docs/get-started/install/windows
```

### Bước 2: Clone và cài dependencies
```bash
cd champu_print
flutter pub get
```

### Bước 3: Build APK
```bash
# APK debug (cài ngay, không cần ký)
flutter build apk --debug

# APK release (nhẹ hơn, nhanh hơn)
flutter build apk --release

# APK nằm tại:
# build/app/outputs/flutter-apk/app-debug.apk
# build/app/outputs/flutter-apk/app-release.apk
```

### Bước 4: Cài APK lên điện thoại
```bash
# Qua ADB (cắm USB + bật USB Debugging)
adb install build/app/outputs/flutter-apk/app-debug.apk

# Hoặc copy file APK qua USB/Zalo/Drive → mở file → cài
# (Cần bật "Cho phép cài từ nguồn không rõ" trong Settings)
```

---

## Cấu hình lần đầu trên điện thoại

### 1. Bật Accessibility Service
```
Settings → Accessibility → Installed Services → CHAMPU Print → BẬT
```
Đọc mô tả → Đồng ý → Service hoạt động.

### 2. Cấp quyền Overlay
```
Settings → Apps → CHAMPU Print → Display over other apps → BẬT
```

### 3. Cấu hình IP máy in trong app
- Mở CHAMPU Print → ⚙️ Cài đặt
- Nhập IP máy in (xem IP ở trang test print của máy)
- Nhấn **Kiểm tra kết nối** → xanh là OK
- Nhấn **Lưu**

### 4. Lấy IP máy in XP-365B
```
Cách 1: Giữ nút Feed lúc bật máy in → tự in trang test có IP
Cách 2: Vào router admin (192.168.1.1) → xem danh sách thiết bị
Cách 3: Set IP tĩnh trên router để IP không thay đổi
```

---

## Cấu trúc dự án

```
champu_print/
├── lib/
│   ├── main.dart                    # Entry point
│   ├── models/
│   │   └── order_item.dart          # Order, OrderItem, LabelData models
│   ├── services/
│   │   ├── order_parser.dart        # Parser engine (linh hoạt, không hard-code)
│   │   ├── print_service.dart       # TCP socket → ZPL → XP-365B
│   │   ├── ocr_service.dart         # Google ML Kit OCR
│   │   ├── accessibility_service.dart # Flutter bridge
│   │   └── settings_service.dart   # SharedPreferences
│   ├── screens/
│   │   ├── home_screen.dart         # Màn hình chính
│   │   ├── print_confirm_screen.dart # Preview + xác nhận in
│   │   ├── ocr_screen.dart          # Chụp ảnh → OCR
│   │   └── settings_screen.dart    # Cài đặt
│   └── widgets/
│       └── label_preview.dart       # Widget hiển thị tem nhãn
└── android/
    └── app/src/main/
        ├── kotlin/com/champu/print/
        │   ├── MainActivity.kt       # Flutter ↔ Android bridge
        │   └── ChampuAccessibilityService.kt # Đọc màn hình
        ├── res/xml/
        │   └── accessibility_service_config.xml
        └── AndroidManifest.xml
```

---

## Thêm app food mới (ngoài Grab/Shopee/Be)

### 1. Thêm package name vào `ChampuAccessibilityService.kt`:
```kotlin
val FOOD_APP_PACKAGES = mapOf(
    "com.grabtaxi.passenger" to "GrabFood",
    "vn.xanhngon.merchant" to "Xanh Ngon",  // ← thêm vào đây
    // ...
)
```

### 2. Thêm vào `accessibility_service_config.xml`:
```xml
android:packageNames="...,vn.xanhngon.merchant"
```

### 3. Rebuild APK:
```bash
flutter build apk --debug
```

---

## Gỡ lỗi thường gặp

| Vấn đề | Nguyên nhân | Giải pháp |
|--------|-------------|-----------|
| Popup không hiện | Accessibility chưa bật | Vào Settings → bật service |
| Popup hiện nhưng món bị sai | Parser chưa nhận ra layout mới | Xem Raw Text trong app → báo lại |
| Không kết nối máy in | IP sai hoặc khác mạng | Kiểm tra IP, đảm bảo cùng WiFi |
| In ra chữ lạ/□□□ | Font ZPL chưa hỗ trợ UTF-8 | Máy in cần firmware mới nhất |
| OCR đọc sai | Ảnh mờ | Chụp rõ hơn, đủ sáng |

---

## Debug Parser

Trong màn hình **Print Confirm**, mở mục **"Raw text từ app food"** để xem toàn bộ text đã đọc được. Đây là công cụ quan trọng để kiểm tra khi parser đọc sai.

---

## Lưu ý bảo mật

- App chỉ đọc text hiển thị trên màn hình, **không thu thập** thông tin khách hàng
- Dữ liệu chỉ lưu local trên thiết bị (IP máy in, cài đặt)
- Không kết nối internet

---

## Liên hệ hỗ trợ

Khi gặp lỗi parser (đọc sai món), hãy chụp màn hình phần **Raw Text** và gửi để cập nhật parser.
