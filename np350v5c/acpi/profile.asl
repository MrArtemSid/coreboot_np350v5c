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
	/* Caller holds ECLK and restores the idle index, even on failure. */
	Method (EVOK, 0, Serialized)
	{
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
		Return ((Local1 == 0x50) && ((Local2 == 6) || (Local2 == 0x0100)) &&
			(Local3 == 0x41414c))
	}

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
		If (EVOK ()) {
			/* Avoid transitions involving the secondary FA80 request. */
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

#if CONFIG(NP350V5C_BATTERY_LIMIT)
	/* OEM SABI 65/66: FAB0 bit 5, not a byte-sized percentage.
	 * 0/1: disable/enable the 80% limit; 2: read the current flag.
	 */
	Method (BCTL, 1, Serialized)
	{
		If (ObjectType (Arg0) != 1) { Return (0xff) }
		If (Arg0 > 2) { Return (0xff) }
		If ((\_SB.PCI0.LPCB.FPCH != 0x1e598086) ||
		    (\_SB.PCI0.LPCB.FDEC != 0x0004fd61)) {
			Return (0xff)
		}
		If (Acquire (ECLK, 100)) { Return (0xff) }
		Local0 = 0xff
		If (EVOK ()) {
			PEHI = 0xf6
			PELO = 0xc1
			If ((PECD & 5) == One) {
				PEHI = 0xfa
				PELO = 0xb0
				Local1 = PECD
				If ((Local1 != 0xff) && (PECD == Local1)) {
					If (Arg0 == 2) {
						Local0 = (Local1 >> 5) & One
					} Else {
						/* EC can change adjacent bits outside ECLK. */
						Local3 = (Local1 & 0xdf) | (Arg0 << 5)
						If ((Local3 != 0xff) && (PECD == Local1)) {
							If (Local1 != Local3) { PECD = Local3 }
							If (PECD == Local3) { Local0 = Arg0 }
						}
					}
				}
			}
		}
		PEHI = 0xf4
		PELO = 0x23
		Release (ECLK)
		Return (Local0)
	}
#endif
}
