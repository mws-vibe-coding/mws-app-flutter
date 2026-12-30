# Ứng dụng đăng nhập Flutter

Ứng dụng mẫu gồm màn hình đăng nhập và màn hình Home, sử dụng API
`POST {BASE_URL}/direct/session` với dữ liệu
`application/x-www-form-urlencoded` (`_username`, `_password`). Mặc định,
`BASE_URL` là `https://xmyworkspace.com`; có thể ghi đè bằng build define.
Chỉ response HTTP 201 có mã phiên dài 36 ký tự mới được coi là đăng nhập thành
công. Response HTTP 403 được hiển thị như lỗi thông tin đăng nhập.

Sau khi đăng nhập, màn hình Home gọi `GET {BASE_URL}/direct/site.json` với
header `Cookie: JSESSIONID=<mã phiên>` để hiển thị các site đã tham gia. Khi
phiên hết hạn, server vẫn trả HTTP 200 với danh sách rỗng nhưng cấp một
`JSESSIONID` khác; ứng dụng dựa vào đó để yêu cầu đăng nhập lại.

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
flutter run -d chrome --web-port=5000 --dart-define=BASE_URL=http://localhost:5000
```

Hoặc chạy `run-web.cmd`. `BASE_URL` phải trùng địa chỉ của ứng dụng: máy chủ dev
của Flutter đọc `web_dev_config.yaml` và chuyển tiếp `/direct/` đến
`https://xmyworkspace.com`, nhờ đó trình duyệt gửi được cookie phiên. Muốn dùng
backend khác thì sửa `target` trong file này.

**Giới hạn:** proxy chỉ có khi chạy `flutter run`. Bản Web release phải được đặt
cùng origin với API (ví dụ qua reverse proxy), nếu không màn hình danh sách site
sẽ báo lỗi.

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

Kiểm thử luồng đăng nhập `demo` trên máy chủ thật và so sánh với dữ liệu Postman
trong `test\fixtures\demo_sites.json` (mặc định bỏ qua vì cần Internet):

```powershell
flutter test test/demo_login_test.dart --dart-define=LIVE_TEST=true
```

## Cấu trúc chính

- `lib\main.dart`: giao diện Login/Home và điều hướng sau đăng nhập.
- `lib\auth_service.dart`: gọi API, gửi `_username`/`_password` và xử lý lỗi.
- `lib\api_config.dart`: đọc `BASE_URL` và tạo URL API.
- `lib\site_service.dart`: tải danh sách site bằng cookie phiên và xử lý lỗi.
- `lib\site.dart`: model và parser kiểm tra cấu trúc JSON của site.
- `test\widget_test.dart`: kiểm tra đăng nhập, danh sách site và Logout.
- `test\site_service_test.dart`: kiểm tra parser, cookie và lỗi tải site.
- `test\demo_login_test.dart`: luồng đăng nhập tài khoản demo và danh sách site.
