/* SPDX-License-Identifier: GPL-2.0-only */

#include <bootblock_common.h>
#include <console/console.h>
#include <delay.h>
#include <device/pci_ops.h>
#include <gpio.h>
#include <southbridge/intel/bd82x6x/pch.h>

#include "dgpu.h"

void mainboard_pch_lpc_setup(void)
{
	pci_write_config16(PCH_LPC_DEV, LPC_IO_DEC, 0);
	pci_write_config16(PCH_LPC_DEV, LPC_EN,
			   CNF2_LPC_EN | CNF1_LPC_EN | MC_LPC_EN | KBC_LPC_EN);
}

#if ENV_BOOTBLOCK
void bootblock_mainboard_init(void)
{
	if (gpio_get(DGPU_PRSNT_N))
		return;

	/*
	 * Allow the rails to settle before releasing reset. PEG training
	 * starts in systemagent_early_init(), before mainboard_early_init().
	 */
	gpio_set(PXS_PWREN, 1);
	mdelay(150);
	if (!gpio_get(VGA_PWRGD)) {
		printk(BIOS_ERR, "Radeon power not good, keeping GPU in reset\n");
		return;
	}
	gpio_set(PXS_RST_N, 1);
}
#endif
