# Sổ Mật Khẩu (PasswordMemo)

Ứng dụng iPhone (SwiftUI, iOS 17+) để ghi nhớ ID và mật khẩu các tài khoản cá nhân. Giao diện đơn giản, dữ liệu được mã hoá và chỉ nằm trên máy.

> Lưu ý: mã nguồn được viết trên máy Windows và **chưa được biên dịch**. Lần build đầu trên Mac có thể cần sửa vài lỗi nhỏ.

## Tính năng

- Danh sách tài khoản, tìm kiếm theo tên / ID / trang web.
- Thêm, sửa, xoá (vuốt sang trái để xoá, có hỏi xác nhận).
- Màn hình chi tiết: mật khẩu ẩn mặc định, chạm biểu tượng con mắt để hiện; nút sao chép ID và mật khẩu.
- Trình tạo mật khẩu: độ dài 8–32, chọn chữ hoa / chữ thường / chữ số / ký hiệu.
- Khoá bằng Face ID / Touch ID, dự phòng bằng mật mã iPhone.
- Tự động khoá: ngay lập tức, sau 30 giây, 1 phút hoặc 5 phút ở chế độ nền.

## Cách build trên Mac

Yêu cầu: macOS có Xcode 15 trở lên (iOS 17 SDK), Homebrew.

```bash
# 1. Cài XcodeGen
brew install xcodegen

# 2. Tạo project Xcode từ project.yml
cd PasswordMemo
xcodegen

# 3. Mở project
open PasswordMemo.xcodeproj
```

Trong Xcode:

1. Chọn target **PasswordMemo** → tab **Signing & Capabilities** → chọn **Team** (Apple ID cá nhân cũng được).
2. Nếu bundle id `com.example.PasswordMemo` bị trùng, đổi sang id riêng (ví dụ `com.tenban.PasswordMemo`).
3. Cắm iPhone (đã đặt mật mã máy), chọn thiết bị và nhấn **Run** (⌘R).
   - Trên Simulator: bật Face ID qua menu *Features → Face ID → Enrolled* và đặt passcode cho Simulator nếu được yêu cầu.

## Mô hình bảo mật

| Thành phần | Cách bảo vệ |
|---|---|
| Dữ liệu tài khoản | Toàn bộ danh sách được chuyển sang JSON rồi mã hoá bằng **AES-256-GCM** (CryptoKit), lưu một tệp duy nhất trong `Application Support/Vault/`. |
| Khoá mã hoá | Khoá 256-bit ngẫu nhiên tạo bằng `SecRandomCopyBytes`, lưu trong **Keychain** với `kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly`, không đồng bộ iCloud (`kSecAttrSynchronizable = false`). Khoá không bao giờ rời khỏi máy và không nằm trong bản sao lưu. |
| Tệp trên đĩa | Ghi nguyên tử (atomic) với `FileProtectionType.complete` (không đọc được khi máy đang khoá) và đánh dấu `isExcludedFromBackup`. |
| Mở ứng dụng | Luôn khoá khi khởi động. Mở bằng `LAPolicy.deviceOwnerAuthentication` (Face ID / Touch ID, dự phòng mật mã máy). |
| Khi rời ứng dụng | Khoá lại khi vào nền (ngay lập tức hoặc theo thời gian đã chọn). Khi khoá, toàn bộ dữ liệu đã giải mã bị xoá khỏi bộ nhớ của ứng dụng. |
| Ảnh chụp đa nhiệm | Khi ứng dụng không ở trạng thái active, một lớp che phủ kín toàn bộ nội dung (kể cả các sheet), nên ảnh trong trình chuyển ứng dụng không lộ thông tin. |
| Quay / chia sẻ màn hình | Khi `UIScreen.isCaptured` bật, nội dung bị che. |
| Clipboard | Sao chép với `localOnly` (không qua Universal Clipboard) và tự hết hạn sau **60 giây**. |
| Khác | Không dùng mạng, không analytics, không thư viện bên thứ ba, không ghi log dữ liệu nhạy cảm. `UserDefaults` chỉ lưu thời gian tự khoá. |

Khi tệp dữ liệu bị hỏng hoặc không tìm thấy khoá, ứng dụng **không tự xoá dữ liệu**: nó hiển thị lỗi, cho phép thử lại, và chỉ khi người dùng xác nhận mới đổi tên tệp cũ (vẫn mã hoá) để bắt đầu kho mới.

## Giới hạn cần biết

- **Không có sao lưu / đồng bộ.** Dữ liệu chỉ nằm trên iPhone này. Mất máy, xoá ứng dụng, hoặc chuyển sang iPhone mới (kể cả khôi phục từ bản sao lưu) thì dữ liệu **không** khôi phục được.
- **Nếu tắt mật mã iPhone**, iOS sẽ xoá khoá trong Keychain (do `WhenPasscodeSetThisDeviceOnly`) → dữ liệu cũ không thể giải mã nữa.
- Bảo mật phụ thuộc vào mật mã iPhone: ai biết mật mã máy thì có thể mở ứng dụng (đây là lựa chọn để dễ dùng, thay cho mật khẩu chính riêng).
- Swift `String` không thể xoá trắng bộ nhớ một cách đảm bảo; ứng dụng bỏ tham chiếu dữ liệu khi khoá, nhưng bản sao tạm trong bộ nhớ có thể còn đến khi hệ thống ghi đè.
- Trong khoảng thời gian chờ tự khoá (30 giây – 5 phút), dữ liệu đã giải mã vẫn ở trong bộ nhớ khi ứng dụng chạy nền.
- Clipboard: trong 60 giây sau khi sao chép, các ứng dụng khác trên máy vẫn có thể đọc nội dung (iOS sẽ hiện thông báo khi dán).
- Không có tiện ích tự điền mật khẩu (AutoFill extension) trong Safari/ứng dụng khác.
- Chưa được biên dịch/kiểm thử trên thiết bị thật.

## Cấu trúc mã nguồn

```
PasswordMemo/
├── project.yml                  # Cấu hình XcodeGen (iOS 17, Info.plist, NSFaceIDUsageDescription)
└── Sources/
    ├── PasswordMemoApp.swift    # Điểm khởi động
    ├── Models/Credential.swift  # Mô hình dữ liệu
    ├── Security/
    │   ├── AuthManager.swift    # Face ID / mật mã, tự khoá
    │   ├── CryptoStore.swift    # AES-GCM, ghi tệp an toàn
    │   ├── KeychainHelper.swift # Lưu khoá trong Keychain
    │   ├── Clipboard.swift      # Sao chép tự hết hạn
    │   ├── PasswordGenerator.swift
    │   └── VaultError.swift
    ├── Store/VaultStore.swift   # Dữ liệu trong bộ nhớ khi đã mở khoá
    └── Views/                   # Giao diện SwiftUI
```
