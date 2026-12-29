/* SPDX-License-Identifier: GPL-2.0-only */

#include <device/azalia_device.h>

static const u32 alc269vc_verbs[] = {
	AZALIA_SUBVENDOR(0, 0x144dc0d8),
	AZALIA_PIN_CFG(0, 0x12, 0x411111f0),
	AZALIA_PIN_CFG(0, 0x14, 0x90170110),
	AZALIA_PIN_CFG(0, 0x15, 0x0421101f),
	AZALIA_PIN_CFG(0, 0x17, 0x411111f0),
	AZALIA_PIN_CFG(0, 0x18, 0x04a11820),
	AZALIA_PIN_CFG(0, 0x19, 0x90a7092f),
	AZALIA_PIN_CFG(0, 0x1a, 0x411111f0),
	AZALIA_PIN_CFG(0, 0x1b, 0x411111f0),
	AZALIA_PIN_CFG(0, 0x1d, 0x4005822d),
	AZALIA_PIN_CFG(0, 0x1e, 0x411111f0),
};

static const u32 intel_display_audio_verbs[] = {
	AZALIA_SUBVENDOR(3, 0x144dc0d8),
	AZALIA_PIN_CFG(3, 0x05, 0x18560010),
	AZALIA_PIN_CFG(3, 0x06, 0x58560020),
	AZALIA_PIN_CFG(3, 0x07, 0x58560030),
};

const u32 pc_beep_verbs[] = {};

static struct azalia_codec mainboard_azalia_codecs[] = {
	{
		.name		= "Realtek ALC269VC",
		.vendor_id	= 0x10ec0269,
		.subsystem_id	= 0x144dc0d8,
		.address	= 0,
		.verbs		= alc269vc_verbs,
		.verb_count	= ARRAY_SIZE(alc269vc_verbs),
	},
	{
		.name		= "Intel PantherPoint HDMI",
		.vendor_id	= 0x80862806,
		.subsystem_id	= 0x144dc0d8,
		.address	= 3,
		.verbs		= intel_display_audio_verbs,
		.verb_count	= ARRAY_SIZE(intel_display_audio_verbs),
	},
};

AZALIA_ARRAY_SIZES;
