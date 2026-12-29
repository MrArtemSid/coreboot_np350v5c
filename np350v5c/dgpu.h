/* SPDX-License-Identifier: GPL-2.0-only */

#ifndef SAMSUNG_NP350V5C_DGPU_H
#define SAMSUNG_NP350V5C_DGPU_H

#define DGPU_ATPX	(CONFIG(ONBOARD_VGA_IS_PRIMARY) && CONFIG(MAINBOARD_USE_LIBGFXINIT))

#define CHELSEA_ID	0x682f1002
#define THAMES_ID	0x68401002
#define SAMSUNG_SSID	0xc0d8144d

/* PCI configuration registers used by AML, checked before publishing ATPX. */
#define PEG_LINK_CONTROL	0xb0
#define PEG_LINK_STATE		0x216
#define PEG_AFE			0xc20
#define DGPU_SSID_SHADOW	0x4c
#define DGPU_PM_CONTROL		0x54
#define DGPU_DEVICE_STATUS	0x62
#define DGPU_LINK_CONTROL	0x68

#define VGA_PWRGD	17
#define PXS_RST_N	50
#define PXS_PWREN	54
#define DGPU_PRSNT_N	67

#endif
