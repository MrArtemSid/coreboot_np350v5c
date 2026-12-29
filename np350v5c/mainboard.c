/* SPDX-License-Identifier: GPL-2.0-only */

#include <acpi/acpi.h>
#include <acpi/acpigen.h>
#include <arch/cpu.h>
#include <cpu/intel/model_206ax/model_206ax.h>
#include <cpu/x86/smm.h>
#include <delay.h>
#include <device/device.h>
#include <device/pci.h>
#include <device/pci_def.h>
#include <device/pci_ids.h>
#include <device/pci_ops.h>
#include <ec/acpi/ec.h>
#include <ec/compal/ene932/ec.h>
#include <gpio.h>
#include <southbridge/intel/common/lpc_def.h>
#include <static.h>

#include "dgpu.h"

void mainboard_suspend_resume(void)
{
	apm_control(APM_CNT_ACPI_ENABLE);
}

static void mainboard_init(void *chip_info)
{
	if (acpi_is_wakeup_s3()) {
		/* On S3, PCI enumeration can start before the Radeon is ready. */
		if (gpio_get(PXS_RST_N))
			mdelay(100);
		return;
	}

	if (!kbc_cleanup_buffers())
		return;

	/* Restore the touchpad and WLAN/Bluetooth settings on a cold boot. */
	ec_write(0xa1, 0x04);
	ec_write(0xbb, 0x0f);
}

static bool atpx_device(const struct device *dev, u16 vendor, u16 device)
{
	return is_dev_enabled(dev) && dev->vendor == vendor && dev->device == device;
}

static bool matching_peg(const struct device *peg)
{
	const struct device *igd = DEV_PTR(igd);

	if (atpx_device(peg, PCI_VID_INTEL, 0x0151) && atpx_device(igd, PCI_VID_INTEL, 0x0166))
		return !CONFIG(NP350V5C_EXPERIMENTAL_ATPX) || IS_IVY_CPU(cpu_get_cpuid());

	return CONFIG(NP350V5C_EXPERIMENTAL_ATPX) && IS_SANDY_CPU(cpu_get_cpuid()) &&
	       atpx_device(peg, PCI_VID_INTEL, 0x0101) &&
	       (atpx_device(igd, PCI_VID_INTEL, 0x0116) || atpx_device(igd, PCI_VID_INTEL, 0x0126));
}

static bool variant_ready(const struct device *peg, const struct device *gpu, u32 id)
{
	if (id == CHELSEA_ID && peg->device == 0x0151)
		return true;

	/* Don't assume that every Thames implements Samsung's subsystem ID shadow. */
	if (id == THAMES_ID) {
		if (pci_read_config32(gpu, PCI_SUBSYSTEM_VENDOR_ID) != SAMSUNG_SSID ||
		    pci_read_config32(gpu, DGPU_SSID_SHADOW) != SAMSUNG_SSID)
			return false;
	}

	/* The Samsung SGON sequence waits for LNKS >= 7. Reject all-ones reads. */
	const u8 state = pci_read_config8(peg, PEG_LINK_STATE) & 0xf;

	return state >= 7 && state != 0xf && !(pci_read_config32(peg, PEG_AFE) & 0x30) &&
	       !(pci_read_config16(peg, PEG_LINK_CONTROL) & PCI_EXP_LNKCTL_LD);
}

static u32 atpx_gpu_id(void)
{
	const struct device *peg = DEV_PTR(peg10);
	const struct device *lpc = DEV_PTR(lpc);

	if (!matching_peg(peg) || !peg->downstream ||
	    !atpx_device(lpc, PCI_VID_INTEL, PCI_DID_INTEL_7_SERIES_HM76))
		return 0;

	if (pci_read_config32(lpc, LPC_GEN2_DEC) != LPC_IO(EC_IO, 8) ||
	    gpio_get(DGPU_PRSNT_N) || !gpio_get(PXS_PWREN) ||
	    !gpio_get(VGA_PWRGD) || !gpio_get(PXS_RST_N))
		return 0;

	const struct device *gpu = pcidev_path_behind(peg->downstream, PCI_DEVFN(0, 0));

	/* The power sequence only handles a single-function Radeon. */
	if (!is_dev_enabled(gpu) || gpu->hdr_type != PCI_HEADER_TYPE_NORMAL)
		return 0;

	const u32 id = PCI_ID(gpu->vendor, gpu->device);

	if (id != CHELSEA_ID && !(CONFIG(NP350V5C_EXPERIMENTAL_ATPX) && id == THAMES_ID))
		return 0;

	if (pci_find_capability(peg, PCI_CAP_ID_PCIE) + PCI_EXP_LNKCTL != PEG_LINK_CONTROL ||
	    pci_find_capability(gpu, PCI_CAP_ID_PM) + PCI_PM_CTRL != DGPU_PM_CONTROL ||
	    pci_find_capability(gpu, PCI_CAP_ID_PCIE) + PCI_EXP_LNKCTL != DGPU_LINK_CONTROL)
		return 0;

	return variant_ready(peg, gpu, id) ? id : 0;
}

static void mainboard_fill_ssdt(const struct device *dev)
{
	const u32 id = atpx_gpu_id();

	if (!id)
		return;

	/* Linux detects switchable graphics by the presence of GFX0.ATPX. */
	acpigen_write_scope("\\_SB.PCI0.PEGP.DEV0");
	acpigen_write_name_integer("PXOK", CONFIG(NP350V5C_EXPERIMENTAL_ATPX) ? id : 1);
	acpigen_write_scope_end();
	acpigen_write_scope("\\_SB.PCI0.GFX0");
	acpigen_write_method_serialized("ATPX", 2);
	acpigen_write_return_namestr("\\_SB.PCI0.PEGP.DEV0.PXCL");
	acpigen_emit_byte(ARG0_OP);
	acpigen_emit_byte(ARG1_OP);
	acpigen_write_method_end();
	acpigen_write_scope_end();
}

static void mainboard_enable(struct device *dev)
{
	if (DGPU_ATPX)
		dev->ops->acpi_fill_ssdt = mainboard_fill_ssdt;
}

struct chip_operations mainboard_ops = {
	.init = mainboard_init,
	.enable_dev = mainboard_enable,
};
