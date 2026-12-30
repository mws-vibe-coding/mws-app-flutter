# Ứng dụng đăng nhập Flutter

Ứng dụng mẫu gồm màn hình đăng nhập và màn hình Home, sử dụng API
`POST {BASE_URL}/direct/session` với dữ liệu
`application/x-www-form-urlencoded` (`_username`, `_password`). Mặc định,
`BASE_URL` là `https://xmyworkspace.com`; có thể ghi đè bằng build define.
Chỉ response HTTP 201 có mã phiên dài 36 ký tự mới được coi là đăng nhập thành
công. Response HTTP 403 được hiển thị như lỗi thông tin đăng nhập.

## Chạy ứng dụng trên Windows

1. Cài Flutter SDK và thêm thư mục `flutter\bin` vào biến môi trường `PATH`.
2. Mở PowerShell hoặc Terminal tại thư mục `source_code\samples\mws_app`.
3. Tải các thư viện cần thiết:

   ```powershell
   flutter pub get
   ```

4. Chạy ứng dụng:

   ```powershell
   flutter run -d windows --dart-define=BASE_URL=https://xmyworkspace.com
   ```

   Thay URL trên bằng địa chỉ backend của môi trường cần kết nối. Nếu không
   truyền `BASE_URL`, ứng dụng sử dụng địa chỉ mặc định ở trên.

## Chạy ứng dụng trên trình duyệt

Tại thư mục dự án, chạy:

```powershell
flutter run -d chrome --web-port=5000 --dart-define=BASE_URL=https://xmyworkspace.com
```

Để đăng nhập được trên Web, máy chủ API cần cho phép CORS cho địa chỉ ứng dụng.

## Kiểm tra chức năng đăng nhập

1. Nhập username và password hợp lệ trên backend.
2. Nhấn **Sign in** và chờ ứng dụng kết nối Internet, xác thực với API.
3. Khi backend trả HTTP 201 cùng mã phiên dài 36 ký tự, màn hình Home xuất hiện.
4. Nhấn **Logout** để quay lại màn hình đăng nhập.
5. Nhập sai thông tin để kiểm tra thông báo lỗi; lỗi kết nối và timeout cũng
   được hiển thị trên màn hình đăng nhập.

## Android, iPhone và macOS

- **Android:** cài Android Studio, Android SDK và tạo/chạy Android Emulator.
  Kiểm tra thiết bị bằng `flutter devices`, sau đó chạy
  `flutter run -d <mã-thiết-bị>`.
- **iPhone và macOS:** cần máy Mac có cài Xcode. Trên đó, dùng
  `flutter run -d ios` hoặc `flutter run -d macos`.
- **Windows:** cần Visual Studio/Visual Studio Build Tools có workload Desktop
  development with C++.

Để đóng gói APK/AAB cho Android hoặc IPA cho iPhone, xem
[hướng dẫn triển khai Mobile](./MOBILE_DEPLOYMENT.md).

Các lệnh kiểm tra hữu ích:

```powershell
flutter doctor
flutter test
flutter analyze
```

## Cấu trúc chính

- `lib\main.dart`: giao diện Login/Home và điều hướng sau đăng nhập.
- `lib\auth_service.dart`: gọi API, gửi `_username`/`_password` và xử lý lỗi.
- `test\widget_test.dart`: kiểm tra đăng nhập, mã phiên, Logout và thông tin sai.
