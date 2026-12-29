/* SPDX-License-Identifier: GPL-2.0-only */

#include <acpi/acpi.h>
#include <device/device.h>
#include <drivers/intel/gma/int15.h>
#include <ec/acpi/ec.h>
#include <ec/compal/ene932/ec.h>

static void mainboard_init(struct device *dev)
{
	if (acpi_is_wakeup_s3() || !kbc_cleanup_buffers())
		return;

	/* Restore the touchpad and WLAN/Bluetooth settings on a cold boot. */
	ec_write(0xa1, 0x04);
	ec_write(0xbb, 0x0f);
}

static void mainboard_enable(struct device *dev)
{
	dev->ops->init = mainboard_init;

	/* FIXME: fix these values. */
	install_intel_vga_int15_handler(GMA_INT15_ACTIVE_LFP_INT_LVDS,
					GMA_INT15_PANEL_FIT_DEFAULT,
					GMA_INT15_BOOT_DISPLAY_DEFAULT, 0);
}

struct chip_operations mainboard_ops = {
	.enable_dev = mainboard_enable,
};
