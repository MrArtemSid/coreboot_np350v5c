/* SPDX-License-Identifier: GPL-2.0-only */

#include <acpi/acpi.h>
#include <cpu/x86/smm.h>
#include <device/device.h>
#include <ec/acpi/ec.h>
#include <ec/compal/ene932/ec.h>

void mainboard_suspend_resume(void)
{
	apm_control(APM_CNT_ACPI_ENABLE);
}

static void mainboard_init(void *chip_info)
{
	if (acpi_is_wakeup_s3() || !kbc_cleanup_buffers())
		return;

	/* Restore the touchpad and WLAN/Bluetooth settings on a cold boot. */
	ec_write(0xa1, 0x04);
	ec_write(0xbb, 0x0f);
}

struct chip_operations mainboard_ops = {
	.init = mainboard_init,
};
