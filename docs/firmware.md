# Firmware Documentation

## Main Application (`firmware/src/main.cpp`)

The main firmware file for the ESP32-C6 WROOM version of NWatch. Contains:

- **Pin definitions:**
  - `OLED_SDA 0`, `OLED_SCL 1` - I2C bus for SH1106 OLED and DS3231 RTC
  - `RTC_ADDR 0x68` - DS3231 I2C address
  - `BTN_LEFT 10`, `BTN_SELECT 20`, `BTN_RIGHT 21` - Three momentary pushbuttons

- **Display:** 128x64 SH1106 OLED
- **Real-time clock:** DS3231
- **Bluetooth:** Native NimBLE (Apple Notification Center Service)
- **Watch faces:** 11 different faces including original, analog, pixel, matrix, cube, etc.
- **Power management:** OLED quiet mode during BLE pairing/discovery (max 20s)
- **Button handling:** Long press (400ms) on SELECT acts as Back function

### Key functions:
- `readKey()` - Reads button states with debounce and long-press detection
- `drawWatch()` - Renders the current watch face
- `processBlePhone()` - Processes BLE notifications from iPhone
- `saveConfig()/loadConfig()` - Persistent settings in Preferences
- `rtcInitialize/rtcReadTime/rtcWriteCurrent` - RTC DS3231 management