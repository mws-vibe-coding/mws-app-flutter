# Đóng gói và triển khai ứng dụng lên điện thoại

Hướng dẫn này dùng cho dự án Flutter hiện tại. Thay `https://xmyworkspace.com`
trong các lệnh bằng URL backend bạn muốn ứng dụng kết nối tới. URL được đóng
gói vào ứng dụng qua `--dart-define=BASE_URL=...`; nếu bỏ qua, app dùng URL mặc
định hiện tại.

Trước khi phát hành, hãy xác nhận backend có thể truy cập từ điện thoại và
dùng HTTPS. Không đặt mật khẩu, khóa ký hay thông tin bí mật trong
`--dart-define`.

## Android

### Chuẩn bị

- Cài Flutter SDK, Android Studio và Android SDK.
- Cài JDK 17.
- Dự án dùng Gradle 9.5.0 và Android Gradle Plugin 9.3.1; mã Java/Kotlin
  được biên dịch với target 17.
- Mở PowerShell tại thư mục gốc dự án.
- Kiểm tra bộ công cụ. `flutter doctor -v` cần hiển thị Java version 17:

```powershell
flutter doctor -v
java -version
```

Nếu Flutter chưa chọn JDK 17, đặt đường dẫn tới JDK 17 đã cài (sửa path nếu
máy bạn cài ở vị trí khác):

```powershell
flutter config --jdk-dir="C:\Program Files\Java\jdk-17"
flutter doctor -v
```

Sau khi xác nhận Java 17, tải dependencies và build:

```powershell
flutter pub get
flutter test
```

### Tạo APK và cài trực tiếp lên điện thoại

Bật **Developer options** và **USB debugging** trên điện thoại, kết nối USB,
sau đó chạy:

```powershell
flutter devices
flutter build apk --release --dart-define=BASE_URL=https://xmyworkspace.com
adb devices
adb install -r .\build\app\outputs\flutter-apk\app-release.apk
```

Nếu `adb devices` chưa liệt kê điện thoại, chấp nhận lời nhắc USB debugging trên
điện thoại và thử lại. APK nằm tại:

```text
build\app\outputs\flutter-apk\app-release.apk
```

Có thể chép APK này sang điện thoại và mở để cài đặt; Android có thể yêu cầu
cho phép cài ứng dụng từ nguồn đó.

### Tạo gói Google Play

Google Play nhận Android App Bundle (AAB):

```powershell
flutter build appbundle --release --dart-define=BASE_URL=https://xmyworkspace.com
```

File được tạo tại:

```text
build\app\outputs\bundle\release\app-release.aab
```

**Cần cấu hình ký phát hành trước khi tải AAB lên Google Play.** Hiện dự án
đang dùng debug signing cho build release; cấu hình này phù hợp để cài thử,
không phải cấu hình phát hành Play Store.

1. Tạo upload key bằng lệnh dưới đây. `keytool` sẽ hỏi thông tin và mật khẩu;
   không dùng mật khẩu mẫu hoặc chia sẻ chúng:

```powershell
keytool -genkey -v -keystore "$env:USERPROFILE\upload-keystore.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

2. Tạo `android\key.properties` (file này đã bị Git ignore) với các giá trị
   thực của bạn:

```properties
storePassword=<mat-khau-keystore>
keyPassword=<mat-khau-key>
keyAlias=upload
storeFile=C:/Users/<ten-user>/upload-keystore.jks
```

3. Trong `android\app\build.gradle.kts`, thêm imports ở đầu file, trước
   `plugins`:

```kotlin
import java.io.FileInputStream
import java.util.Properties
```

   Sau khối `plugins`, tải file cấu hình:

```kotlin
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
```

   Trong khối `android`, thêm signing config:

```kotlin
signingConfigs {
    create("release") {
        keyAlias = keystoreProperties["keyAlias"] as String
        keyPassword = keystoreProperties["keyPassword"] as String
        storeFile = file(keystoreProperties["storeFile"] as String)
        storePassword = keystoreProperties["storePassword"] as String
    }
}
```

   Trong `buildTypes.release`, thay signing config `debug` hiện tại bằng:

```kotlin
signingConfig = signingConfigs.getByName("release")
```

Không commit `key.properties` hoặc keystore, và không mất keystore/mật khẩu:
các bản cập nhật phải được ký đúng theo cấu hình phát hành.

Trước khi phát hành công khai, đổi `applicationId` mẫu
`com.example.mws_app` thành mã ứng dụng duy nhất của bạn trong
`android\app\build.gradle.kts`.

## iPhone

**Bắt buộc dùng máy Mac** có Xcode và Flutter để build hoặc ký ứng dụng iOS;
không thể tạo bản iPhone trực tiếp trên Windows.

### Chuẩn bị ký ứng dụng

1. Cài Xcode, mở Xcode ít nhất một lần và cài các thành phần iOS cần thiết.
2. Đăng nhập Apple ID trong Xcode. Phân phối qua TestFlight/App Store cần
   Apple Developer Program.
3. Trên máy Mac, mở workspace:

```bash
open ios/Runner.xcworkspace
```

4. Trong Xcode, chọn target **Runner** → **Signing & Capabilities**, bật
   **Automatically manage signing**, chọn **Team** và đặt Bundle Identifier
   duy nhất. Bundle Identifier mẫu hiện tại là `com.example.mwsApp`.

### Cài thử trên iPhone đang kết nối

Kết nối iPhone với máy Mac, xác nhận tin cậy thiết bị và bật Developer Mode nếu
iOS yêu cầu. Tại thư mục gốc dự án, chạy:

```bash
flutter doctor -v
flutter pub get
flutter devices
flutter run --release -d <DEVICE_ID> --dart-define=BASE_URL=https://xmyworkspace.com
```

Thay `<DEVICE_ID>` bằng mã thiết bị do `flutter devices` hiển thị. Thiết bị
cần được Xcode ký/cấp phép phù hợp với Team đã chọn.

### Tạo IPA để phân phối

Sau khi cấu hình signing trong Xcode:

```bash
flutter build ipa --release --dart-define=BASE_URL=https://xmyworkspace.com
```

IPA thường nằm trong `build/ios/ipa/`. Dùng Transporter hoặc Xcode Organizer
để tải bản đã ký lên App Store Connect/TestFlight. Muốn cài bản thử nghiệm cho
thiết bị ngoài danh sách phát triển, cần chọn phương thức phân phối và
provisioning phù hợp trong Apple Developer/Xcode.

## Phiên bản ứng dụng

Phiên bản hiện đặt trong `pubspec.yaml` (`version: 1.0.0+1`). Có thể chỉ định
phiên bản khi build, ví dụ:

```powershell
flutter build apk --release --build-name=1.0.1 --build-number=2 --dart-define=BASE_URL=https://xmyworkspace.com
```

Trên macOS, có thể dùng cùng tùy chọn `--build-name` và `--build-number` cho
lệnh `flutter build ipa`. Tăng build number mỗi lần tải bản mới lên cửa hàng.
