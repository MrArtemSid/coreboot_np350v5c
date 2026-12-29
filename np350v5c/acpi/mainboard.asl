/* SPDX-License-Identifier: GPL-2.0-only */

Scope (\_GPE)
{
	Method (_L1F, 0, Serialized)
	{
		/* A pending GPE can be delivered again after resume. */
		If (GP15) {
			GIV1 |= 0x80
		} Else {
			GIV1 &= 0x7f
		}
		Notify (\_SB.LID0, 0x80)
	}
}

Scope (\_SB)
{
	Device (LID0)
	{
		Name (_HID, EisaId ("PNP0C0D"))
		Name (_PRW, Package () { 0x1f, 3 })
		Method (_LID, 0)
		{
			\LIDS = GP15
			Return (\LIDS)
		}
	}

	/* Callbacks used by the Compal EC query methods. */
	Device (MB)
	{
		Name (_HID, EisaId ("PNP0C01"))
		Method (BRTU) { \_SB.PCI0.GFX0.INCB () }
		Method (BRTD) { \_SB.PCI0.GFX0.DECB () }
		Method (LIDO) { Notify (\_SB.LID0, 0x80) }
		Method (LIDC) { Notify (\_SB.LID0, 0x80) }
		Method (DSPS) { Notify (\_SB.PCI0.GFX0, 0x80) }
		Method (WLTG) { /* No ACPI radio switch. */ }
	}
}
