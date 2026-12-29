/* SPDX-License-Identifier: GPL-2.0-only */

#include <cpu/x86/smm.h>
#include <ec/compal/ene932/ec.h>

int mainboard_smi_apmc(u8 apmc)
{
	/* Select Compal SCI or legacy event delivery through the KBC. */
	if (apmc == APM_CNT_ACPI_ENABLE || apmc == APM_CNT_ACPI_DISABLE) {
		ec_kbc_write_cmd(0x59);
		ec_kbc_write_ib(apmc == APM_CNT_ACPI_ENABLE ? 0xe8 : 0xe9);
	}
	return 0;
}
