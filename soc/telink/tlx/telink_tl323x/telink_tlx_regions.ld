/*
 * Copyright (c) 2026 Telink Semiconductor
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#if (CONFIG_IEEE802154_TLX_BLE_COEXIST && !CONFIG_MCUBOOT) || CONFIG_MCUBOOT || \
    CONFIG_TELINK_TL323X_UNIFIED_SRAM
	/* Concurrent BLE + 802.15.4 application image, the MCUboot image with
	 * parallel verification and images that opt in via
	 * TELINK_TL323X_UNIFIED_SRAM use the whole 160 KB SRAM
	 * (0x68000..0x90000) as one contiguous region. SRAM_SIZE is set to
	 * 160 KB for these configurations, so RAMABLE_REGION covers the full
	 * range and RAM_ILM_N is unused.
	 */
	#define TELINK_RAM_REGION              RAMABLE_REGION
	#define TELINK_RAM_CODE_REGION         RAMABLE_REGION
	#define TELINK_RAM_CODE_RET_REGION     RAMABLE_REGION
	#define TELINK_RAM_DATA_REGION         RAMABLE_REGION
	#define TELINK_RAM_CODE_BLE_REGION     RAMABLE_REGION
#elif !CONFIG_SOC_SERIES_RISCV_TELINK_TLX_RETENTION
	#define TELINK_RAM_REGION              RAMABLE_REGION
	#define TELINK_RAM_CODE_REGION         RAM_ILM_N
	#define TELINK_RAM_CODE_RET_REGION     RAMABLE_REGION
	#define TELINK_RAM_DATA_REGION         RAM_ILM_N
	#define TELINK_RAM_CODE_BLE_REGION     RAM_ILM_N
#else
	/* Retention layout, MCUboot image or application image without
	 * BLE/802.15.4 coexistence: keep the previous split layout
	 * (retention RAM + non-retention RAM). The MCUboot image needs the
	 * extra RAM_ILM_N area to avoid bootloader RAM overflow with LZMA.
	 */
	#define TELINK_RAM_REGION              RAMABLE_REGION
	#define TELINK_RAM_CODE_RET_REGION     RAMABLE_REGION
	#define TELINK_RAM_DATA_REGION         RAM_ILM_N
	#define TELINK_RAM_CODE_BLE_REGION     RAM_ILM_N
	#define TELINK_RAM_CODE_REGION         RAM_ILM_N
#endif
