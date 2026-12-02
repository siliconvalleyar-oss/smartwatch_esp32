# NWatch ESP32-C6 Web Installer — 6.7.2

Trang web tĩnh để cài NWatch cho **ESP32-C6-WROOM-1** trực tiếp bằng ESP Web
Tools, cộng với bản build PlatformIO tương ứng trong `code/`.

## Chạy cục bộ

```bash
python3 -m http.server 4173
```

Mở `http://localhost:4173`. Web Serial hoạt động trên localhost hoặc HTTPS; bản
triển khai chính nên dùng GitHub Pages.

## Triển khai GitHub Pages

Đưa toàn bộ nội dung thư mục này lên nhánh `main`, sau đó chọn
**Settings → Pages → Deploy from a branch → main / root**.

## Firmware 6.7.2 (C6)

- Chip: ESP32-C6-WROOM-1, flash 4 MB, DIO, 40 MHz.
- GPIO: SDA 0, SCL 1, UP 10, SELECT 20 (giữ 400 ms = Back), DOWN 21. Nối nút
  xuống GND, firmware bật pull-up nội.
- Native NimBLE của ESP-IDF 5.5 (`nimble_port_init`/`nimble_port_deinit`), giữ
  nguyên UI, watchface, app, RTC và cấu hình tiết kiệm điện (80 MHz, −6 dBm,
  modem sleep).
- Installer ghi từng phần có tiền tố phiên bản trong `firmware/`: bootloader
  tại 0x0, partition table tại 0x8000, OTA selector tại 0xe000, ứng dụng tại
  0x10000. Không phần nào chạm NVS 0x9000–0xdfff.
- **Để trống "Erase device"** nếu muốn giữ cài đặt/bond. Manifest cố ý bật hộp
  thoại: giá trị `false` của ESP Web Tools sẽ xoá mặc định khi không có Improv.
- Cập nhật thủ công app-only: `firmware/nwatch-esp32c6-stage6.7.2-app-only.bin`
  tại **0x10000**, không bao giờ ở 0x0; DIO, 40 MHz, 4 MB, không Erase All.
- Ứng dụng 799.760 byte trên đĩa (39,3 % của slot OTA 0x1F0000), 24.960 byte
  RAM tĩnh.
- Khi chuyển từ ROM Bluedroid cũ: Forget thiết bị trên iPhone và Reset Pairing
  trên đồng hồ một lần.
- Source: `downloads/nwatch-esp32c6-stage6.7.2-source.zip` — project PlatformIO,
  `sdkconfig.defaults`, asset watchface, test host, giấy phép GPL.

## Ngôn ngữ

Tiếng Việt mặc định cho `Asia/Ho_Chi_Minh` / `Asia/Saigon`; tiếng Anh cho múi
giờ khác hoặc không xác định. Nút VI/EN ghi đè và lưu trong localStorage. Không
dùng geolocation. Hộp thoại của ESP Web Tools vẫn theo ngôn ngữ upstream.

## Kiểm tra

`node site.test.cjs` kiểm tra độ phủ bản dịch, mặc định theo múi giờ, ghi đè
ngôn ngữ, offset manifest của C6, việc các file firmware là ảnh ESP32-C6 thật
(không phải placeholder), vùng ghi không chạm NVS, cờ Erase và sự tồn tại của
file tải về.

## Trạng thái xác minh

Build C6 đã chạy thành công và các test host của firmware vẫn qua; **chưa nạp
thử lên phần cứng thật**, nên cặp BLE/ANCS, độ tương phản OLED trên rail C6 và
ba nút GPIO vẫn cần kiểm tra trên bàn.

## Credits

- Original NWatch: Zak Kemble
- ESP32-C3 / C6 rebuild: Huy Vector
