# TL521X Secure Boot / MCUboot 信任链 working 分支说明

> 日期：2026-12-02
> 状态：draft（功能代码 + GPIO/PRINTK/单槽 debug 配置）
> 构建根目录：`/home/damien/zephyrproject/wt-tl521x-sb`

## 1. 目录布局

为了保持 `${ZEPHYR_BASE}/../bootloader/mcuboot` 和 `modules/hal/*` 的相对路径不变，使用镜像 worktree：

```text
/home/damien/zephyrproject/wt-tl521x-sb/
├── .west/config
├── zephyr/                              # feat/tl521x-secure-boot-trust-chain
├── bootloader/mcuboot/                  # feat/tl521x-secure-boot-trust-chain
├── modules/hal/telink/                  # feat/tl521x-secure-boot-trust-chain
├── modules/hal/telink_ble_sdk/          # feat/tl521x-secure-boot-trust-chain
└── connectedhomeip/                     # feat/tl521x-secure-boot-trust-chain
```

Matter worktree 的 submodule 内容通过 symlink 指向主工作树
`~/zephyrproject/connectedhomeip/third_party/...`，避免重复 checkout。

## 2. 分支与提交

| 仓库 | 基线 | 分支 HEAD | 说明 |
|---|---|---|---|
| zephyr | `dev-tlk_v4.1` @ `aa2b36d8f64` | `98c5739259b` + 本说明提交 | `abd716debe2` DVDD/PLL + 32k cal；`64f826fee41` PA2 debug marker；`98c5739259b` MCUboot 大镜像 32K watchdog 120 s |
| mcuboot | `ce0da85c` | `a530f1b3` | `efa5707a` 并行 ECDSA 验签 draft；`a530f1b3` 单槽 debug 配置 |
| hal_telink | `8fcecd7` | `3b594b9` | `14920dd` 并行 verify helper；`3b594b9` 并行验签主循环喂 32K watchdog |
| telink_ble_sdk | `71193c3` | `71193c3` | 基线已包含 efuse API，无额外提交 |
| connectedhomeip / tl_matter | `dev-tlk_v1.6.1` @ `35c28a170dc` | `01433f2fc9d` | `b5cee123860` overlay 转发；`58305fb2d55` EVK40D overlay；`3e4a412827e` ECDSA + parallel verify；`69280af1a8e` RDI 使能；`01433f2fc9d` 可关闭 Thread prescan |

> 测试私钥 `ecdsa_private_key.pem` 只保留在本地 mcuboot worktree，**未提交**到分支。

## 3. 构建环境

```bash
B=/home/damien/zephyrproject/wt-tl521x-sb
source /home/damien/zephyrproject/connectedhomeip/.environment/activate.sh
export ZEPHYR_BASE=$B/zephyr
export ZEPHYR_SDK_INSTALL_DIR=/home/damien/zephyr-sdk-0.17.0
export ZEPHYR_TOOLCHAIN_VARIANT=zephyr
```

注意：

- `activate.sh` 会清空 `ZEPHYR_TOOLCHAIN_VARIANT`，必须显式重新导出为 `zephyr`。
- `gn` 由 `.environment/cipd/packages/pigweed` 提供。
- Matter worktree 的 `.environment` 是指向主工作树的 symlink；`build_overrides/pigweed_environment.gni` 从主工作树复制。

## 4. 构建结果

### 4.1 MCUboot

| 配置 | 大小 | 关键配置 |
|---|---:|---|
| 4 MB lighting-app 的 MCUboot | 64,371 B | ECDSA P-256，parallel verify，LZMA=0 |
| 2 MB light-switch-app 的 MCUboot | 73,827 B | ECDSA P-256，parallel verify，LZMA=1 |

两者都小于对应 `boot_partition`：

- 4 MB：`0x16000` = 90,112 B
- 2 MB：`0x15000` = 86,016 B

### 4.2 4 MB EVK40D lighting-app

| 产物 | 大小 | SHA-256 |
|---|---:|---|
| `zephyr.bin` | 920,072 B | `705334a1a565a418ddc0d3d26902a7efa3b7dcb643e7668bbc6f40766b261220` |
| `zephyr.signed.bin` | 920,223 B | `de9e6ba29cacecfaa7284d31749eb2a1f6dcd9e7dd9224a2b4b6643e9f2dedbd` |
| `mcuboot.bin` | 64,371 B | `0e2beaa8201eaa70c55d06cdb3d027002e214c59fad62e3dc19f6a6fe7357524` |
| `merged.bin` | 1,010,335 B | `dbbf45ea9e29d1c378b456ec533d586f0819d3f704f967f99db1e8c5631e813f` |

- `merged.bin`：MCUboot @ 0，App signed @ `0x16000`
- `imgtool verify`：通过
- 关键配置：`CONFIG_SECURE_PROGRAMMING=y`、`CONFIG_CHIP_FACTORY_DATA=y`、`CONFIG_BOOTLOADER_MCUBOOT=y`、`CONFIG_BOOT_SIGNATURE_TYPE_ECDSA_P256=y`、`CONFIG_BOOT_TELINK_PARALLEL_VERIFY=y`

### 4.3 2 MB EVK64D light-switch-app

| 产物 | 大小 | SHA-256 |
|---|---:|---|
| `zephyr.bin` | 922,733 B | `7e4c661cca1bf774c8efb5e862f06fd0808b6d19426323540f20a04a48342c31` |
| `zephyr.signed.bin` | 922,885 B | `5861f20a263d3b211af92766db8f49fb2eedeae7b83b795c9808ac09fbedd5a2` |
| `mcuboot.bin` | 73,827 B | `8fc81ee7596bd98fbaac4584e53dda46977c5bdf29299f69fed67f310e446049` |
| `merged.bin` | 1,008,901 B | `85ee36fe108c9f5726e081a57e029039288a52606fa0be0b4a707a7e9dd295f9` |
| `merged_dfu.lzma.bin` | 534,807 B | — |
| `matter.ota` | 534,809 B | `90d4a11b2e7d21008564fcc5c167e9033514308c821a204b3492d2a44793e770` |

- `merged.bin`：MCUboot @ 0，App signed @ `0x15000`
- App ROM：922,733 / 1,152 KB = 78.22%，slot0 余量约 257 KB
- `imgtool verify`：通过

## 5. 已知事项

- 当前 Matter 构建使用 **双槽 + swap**；`CONFIG_BOOT_VALIDATE_SLOT0_ONCE=y`，不是每次启动完整校验。若要做严格信任链验证，需显式打开 `CONFIG_BOOT_VALIDATE_SLOT0=y` 并关闭 `ONCE`。
- `tl521x_single_slot_debug.conf` 已提供，但默认不参与 Matter 构建；只用于单槽 bring-up。
- 测试私钥未提交；复现时需要本地准备 `bootloader/mcuboot/ecdsa_private_key.pem`。
- `connectedhomeip` 分支推送如果遇到 GitHub SSH 连接问题，可在网络恢复后重试或从其他机器推送。
- eFuse readback / Secure Boot / Secure Debug 实板验证待 socket 板和更新版 BDT 到位后执行。

## 6. RDI 测试固件包（2026-12-04）

- 目录：`internal/secureboot/TL521X/test_firmware_20261204/`
- zip：`internal/secureboot/TL521X/test_firmware_20261204.zip`
- zip SHA-256：`510cdad521cb45542cc52c637a54a6a3e9ae087208844476be7670ab8824ef67`
- 内容：
  - `4mb_lighting/`：4 MB EVK40D lighting-app，RDI 已开
  - `2mb_lightswitch/`：2 MB EVK64D light-switch-app，RDI、LZMA、OTA
  - `4mb_dual_mode/`：4 MB EVK40D Matter + Zigbee dual-mode，`merged.bin` 已合并 Zigbee @ `0x1B0000`
  - `provisioning/4mb`、`provisioning/2mb`：factory data + DAC
  - `zigbee/Zigbee-SampleDemo.bin`：4 MB dual-mode 使用的 Zigbee 固件
  - `keys/ecdsa_public_key.pem`：MCUboot / App 签名公钥（私钥未包含）
- 三个目标均确认 `CHIP_ENABLE_ROTATING_DEVICE_ID=1`，`imgtool verify` 通过。
- 4 MB dual-mode 的 MCUboot 使用**软件验签**（`CONFIG_BOOT_TELINK_PARALLEL_VERIFY=n`）：1.9 MB Matter+Zigbee 镜像在硬件并行验签下会被 32K watchdog 反复复位（~32 s）。包内 `mcuboot.bin` 为 56,707 B，`merged.bin` 已按软件验签 MCUboot 重新生成。
- 实板（TL5218C socket + TLSR9268N）验证：
  - eFuse 213 全 0，`CHIP_ID:aa1200000000000000000055`；
  - boot flag `0x55`：Matter 启动，VID `0xFFF2` / PID `0x8001` / PIN `12104939` / Discriminator `1338`；
  - boot flag `0xFF`：Zigbee 启动（`start adr is 201b0000`）。
- 原固件 Thread prescan 扫描到外部 `otzb` 网络时，openthread 线程在 `Mac::Frame::FindPayloadIndex` 崩溃，
  BLE 广播被 prescan 推迟，nRF Connect 看不到设备。启用 `CONFIG_CHIP_DISABLE_THREAD_PRESCAN=y` 后：
  ```text
  Thread prescan disabled; starting BLE directly
  CHIPoBLE advertising started
  ```
  BLE 广播恢复正常。
