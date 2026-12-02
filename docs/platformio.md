# PlatformIO Documentation

## Configuration (`code/platformio.ini`)

### Environment: `esp32-c6-wroom`
- **Platform:** pioarduino (required for ESP32-C6 Arduino support)
- **Board:** esp32-c6-devkitc-1
- **Framework:** arduino, espidf
- **Monitor speed:** 115200

### Flash settings
- `flash_mode: dio`
- `f_flash: 40000000L` (40MHz)
- `partitions: partitions.csv`

### Build flags
- `DUINO_USB_CDC_ON_BOOT=1`
- `DUINO_USB_MODE=1`
- `CORE_DEBUG_LEVEL=3`

### Platform URL
```
https://github.com/pioarduino/platform-espressif32/releases/download/55.03.312-1/platform-espressif32.zip
```

## Partition Table (`code/partitions.csv`)

4MB flash configuration:
- NVS: 0x9000, 0x5000
- OTA data: 0xe000, 0x2000
- app0: 0x10000, 0x1F0000
- app1: 0x200000, 0x1F0000
- coredump: 0x3F0000, 0x10000

## CMakeLists.txt (`code/CMakeLists.txt`)

Basic ESP-IDF cmake project:
```cmake
cmake_minimum_required(VERSION 3.16)
include($ENV{IDF_PATH}/tools/cmake/project.cmake)
project(nwatch_esp32c6_ble)
```