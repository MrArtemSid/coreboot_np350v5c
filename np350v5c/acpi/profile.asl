/* SPDX-License-Identifier: GPL-2.0-only */

Scope (\_SB.PCI0.LPCB)
{
	Field (LPC0, DWordAcc, NoLock, Preserve) {
		FPCH, 32,
		Offset (0x88),
		FDEC, 32
	}
}

Scope (\_SB.PCI0.PEGP.DEV0)
{
	/* 0/1: request Normal/Silent. 2: read the acknowledged profile. */
	Method (FCTL, 1, Serialized)
	{
		If (ObjectType (Arg0) != 1) { Return (0xff) }
		If (Arg0 > 2) { Return (0xff) }
		If ((\_SB.PCI0.LPCB.FPCH != 0x1e598086) ||
		    (\_SB.PCI0.LPCB.FDEC != 0x0004fd61)) {
			Return (0xff)
		}
		If (Acquire (ECLK, 100)) { Return (0xff) }
		Local0 = 0xff
		/* P06AAL and P10AAL store their version digits as numbers. */
		PEHI = 0xfa
		PELO = 0x97
		Local1 = PECD
		PELO = 0x98
		Local2 = PECD
		PELO = 0x99
		Local2 = (Local2 << 8) | PECD
		PELO = 0x9a
		Local3 = PECD
		PELO = 0x9b
		Local3 = (Local3 << 8) | PECD
		PELO = 0x9c
		Local3 = (Local3 << 8) | PECD
		If ((Local1 == 0x50) && ((Local2 == 6) || (Local2 == 0x0100)) &&
		    (Local3 == 0x41414c)) {
			/* FA80 overrides this policy. Never overwrite another mode. */
			PELO = 0x80
			Local1 = PECD
			PELO = 0x91
			Local2 = PECD
			PEHI = 0xf6
			PELO = 0xc1
			Local3 = PECD
			If (!Local1 && (Local2 <= One) && ((Local3 & 5) == One)) {
				If (Arg0 == 2) {
					/* F768 mirrors FA91 after EC policy processing. */
					PEHI = 0xf7
					PELO = 0x68
					Local4 = PECD
					PEHI = 0xf4
					PELO = 0x02
					Local5 = PECD & 0x0f
					Local0 = 0xfe
					If ((Local2 == Local4) && (Local5 == (One << Local2))) {
						Local0 = Local2
					}
				} Else {
					/* Preserve auxiliary flags and all thermal thresholds. */
					PEHI = 0xfa
					PELO = 0x91
					If (PECD == Local2) {
						If (Arg0 != Local2) { PECD = Arg0 }
						If (PECD == Arg0) { Local0 = Zero }
					}
				}
			}
		}
		PEHI = 0xf4
		PELO = 0x23
		Release (ECLK)
		Return (Local0)
	}
}
