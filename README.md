# Ứng dụng đăng nhập Flutter

Ứng dụng mẫu gồm màn hình đăng nhập và màn hình Home, sử dụng API
`https://xmyworkspace.com/direct/session`. Tài khoản trải nghiệm là `demo` /
`demo`; thông tin này đã được điền sẵn trong form.

## Chạy ứng dụng trên Windows

1. Cài Flutter SDK và thêm thư mục `flutter\bin` vào biến môi trường `PATH`.
2. Mở PowerShell hoặc Terminal tại thư mục `source_code\samples\mws_app`.
3. Tải các thư viện cần thiết:

   ```powershell
   flutter pub get
   ```

4. Chạy ứng dụng:

   ```powershell
   flutter run -d windows
   ```

## Chạy ứng dụng trên trình duyệt

Tại thư mục dự án, chạy:

```powershell
flutter run -d chrome
```

Màn hình Web vẫn chạy bình thường, nhưng API hiện chưa bật CORS (đã kiểm tra
phản hồi máy chủ). Vì vậy trình duyệt sẽ chặn yêu cầu đăng nhập. Để đăng nhập
được trên Web, máy chủ API cần cho phép CORS cho địa chỉ ứng dụng; Android và
Windows không bị giới hạn CORS của trình duyệt.

## Kiểm tra chức năng đăng nhập

1. Để nguyên `demo` trong cả hai ô Username và Password.
2. Nhấn **Sign in** và chờ ứng dụng kết nối Internet, xác thực với API.
3. Khi đăng nhập thành công, màn hình Home hiển thị thông báo và mã phiên API
   trả về.
4. Nhấn **Logout** để quay lại màn hình đăng nhập.
5. Có thể nhập mật khẩu sai để kiểm tra thông báo lỗi.

## Android, iPhone và macOS

- **Android:** cài Android Studio và Android SDK. Dự án dùng Java 17; nếu
  Flutter đang chọn JDK khác, chỉ định JDK 17 (đường dẫn tùy theo máy):

  ```powershell
  flutter config --jdk-dir="C:\Program Files\Java\jdk-17"
  flutter doctor -v
  ```

  Tải các thư viện và tạo APK release để cài trên điện thoại:

  ```powershell
  flutter pub get
  flutter build apk --release
  ```

  APK được tạo tại
  `build\app\outputs\flutter-apk\app-release.apk`. Có thể chép file này sang
  điện thoại để cài đặt. Để chạy trực tiếp trên thiết bị hoặc emulator, kiểm
  tra bằng `flutter devices`, sau đó chạy `flutter run -d <mã-thiết-bị>`.
- **iPhone và macOS:** cần máy Mac có cài Xcode. Trên đó, dùng
  `flutter run -d ios` hoặc `flutter run -d macos`.
- **Windows:** cần Visual Studio/Visual Studio Build Tools có workload Desktop
  development with C++.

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
