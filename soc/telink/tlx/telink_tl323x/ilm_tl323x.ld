/*
 * Copyright (c) 2024 Telink Semiconductor
 *
 * SPDX-License-Identifier: Apache-2.0
 */

#include "telink_tlx_regions.ld"

#if !CONFIG_IEEE802154_TLX_BLE_COEXIST
/* Non-coexistence builds keep the previous split RAM layout, so
 * retention_reset stays here to preserve the original link order.
 */
SECTION_DATA_PROLOGUE(retention_reset,,)
{
	. = ALIGN(4);
	KEEP(*(.retention_reset.*))

	PROVIDE (_RETENTION_RESET_VMA_END = .);
	PROVIDE (_RETENTION_RESET_VMA_START = ADDR(retention_reset));
	PROVIDE (_RETENTION_RESET_LMA_START = LOADADDR(retention_reset));
} GROUP_DATA_LINK_IN(TELINK_RAM_REGION, ROMABLE_REGION)
#endif /* !CONFIG_IEEE802154_TLX_BLE_COEXIST */

SECTION_DATA_PROLOGUE(aes_data,,)
{
	. = ALIGN(4);
	*(.aes_data)
	*(".aes_data.*")

	PROVIDE (_AES_DATA_VMA_END = .);
	PROVIDE (_AES_DATA_VMA_START = ADDR(aes_data));
} GROUP_DATA_LINK_IN(TELINK_RAM_REGION, ROMABLE_REGION)

SECTION_DATA_PROLOGUE(retention_data,,)
{
	. = ALIGN(4);
	*(.retention_data)
	*(".retention_data.*")
	*(.retention_data_ble)
	*(".retention_data_ble.*")

	PROVIDE (_RETENTION_DATA_VMA_END = .);
	PROVIDE (_RETENTION_DATA_VMA_START = ADDR(retention_data));
	PROVIDE (_RETENTION_DATA_LMA_START = LOADADDR(retention_data));
} GROUP_DATA_LINK_IN(TELINK_RAM_REGION, ROMABLE_REGION)

SECTION_DATA_PROLOGUE(ram_code_retention,,)
{
	. = ALIGN(4);
	*(.ram_code_retention)
	*(".ram_code_retention.*")

	PROVIDE (_RAMCODE_RET_VMA_END = .);
	PROVIDE (_RAMCODE_RET_VMA_START = ADDR(ram_code_retention));
	PROVIDE (_RAMCODE_RET_LMA_START = LOADADDR(ram_code_retention));
} GROUP_DATA_LINK_IN(TELINK_RAM_CODE_RET_REGION, ROMABLE_REGION)

SECTION_DATA_PROLOGUE(ram_code,,)
{
	. = ALIGN(4);
	*(.ram_code)
	*(".ram_code.*")
	*(.ram_code_ble)
	*(".ram_code_ble.*")

	. = ALIGN(4);
#if defined(CONFIG_MCUBOOT) && defined(CONFIG_BOOT_TELINK_PARALLEL_VERIFY)
	/* Parallel verification stops MSPI XIP while the DMA/HASH/PKE engines
	 * run, so every function and constant reached in that window must
	 * execute from SRAM. The Telink peripheral library is LTO IR, which the
	 * linker plugin folds into a single .text per partition, so the whole
	 * partition is moved here. The libc mem* routines are reached through
	 * memcpy_/memset_/memcmp_ and must move as well.
	 */
	*ltrans*.o(.text* .rodata* .srodata*)
	*(.text.memcpy) *(.text.memset) *(.text.memcmp) *(.text.memmove)
	*(.text.*memcpy*) *(.text.*memset*) *(.text.*memcmp*) *(.text.*memmove*)
	*(.rodata.memcpy*) *(.rodata.memset*) *(.rodata.memcmp*)
	. = ALIGN(4);
#endif
	PROVIDE (_RAMCODE_VMA_END = .);
	PROVIDE (_RAMCODE_VMA_START = ADDR(ram_code));
	PROVIDE (_RAMCODE_LMA_START = LOADADDR(ram_code));
} GROUP_DATA_LINK_IN(TELINK_RAM_CODE_REGION, ROMABLE_REGION)

SECTION_DATA_PROLOGUE(noinit_ilm, (NOLOAD),)
{
	. = ALIGN(4);
	*(.noinit)
	*(".noinit.*")
} GROUP_DATA_LINK_IN(TELINK_RAM_REGION, TELINK_RAM_REGION)

#if defined(CONFIG_MCUBOOT) && defined(CONFIG_BOOT_TELINK_PARALLEL_VERIFY)
/* With parallel verification the RISC-V arch linker no longer places
 * .text/.rodata in the regular ROM sections; it expects the SoC fragment to
 * take them. The verification window lives in ram_code, so keep the rest of
 * the image in flash through an explicit section.
 */
SECTION_PROLOGUE(text_rest,,)
{
	. = ALIGN(4);
	*(.text)
	*(".text.*")
	*(.gnu.linkonce.t.*)
	. = ALIGN(4);
	*(.srodata)
	*(".srodata.*")
	*(.rodata)
	*(".rodata.*")
	*(.gnu.linkonce.r.*)
	*(.sdata2 .sdata2.* .gnu.linkonce.s2.*)
} GROUP_LINK_IN(ROMABLE_REGION)
#endif
