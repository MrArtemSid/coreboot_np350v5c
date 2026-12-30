/* SPDX-License-Identifier: GPL-2.0-only */

/* Samsung Galaxy Book ACPI protocol subset: two EC profiles, no OEM SMI. */
Scope (\_SB)
{
	Device (SCAI)
	{
		Name (_HID, "SAM0426")
		Name (_STR, Unicode ("NP350V5C EC profile compatibility"))
		Name (ENAB, Zero)
		Name (PMEN, Zero)
		Name (PGID, ToUUID ("8246028d-8bca-4a55-ba0f-6f1e6b921b8f"))

		Method (_STA, 0, Serialized)
		{
			If (\_SB.PCI0.PEGP.DEV0.FCTL (2) <= One) {
				Return (0x0f)
			}
			Return (Zero)
		}

		Method (SDLS, 1, Serialized)
		{
			If (ObjectType (Arg0) != 1) { Return (One) }
			If (Arg0 > One) { Return (One) }
			PMEN = Zero
			ENAB = Arg0
			Return (Zero)
		}

		/* Decline optional settings rather than advertising phantom devices. */
		Method (CSFI, 1, Serialized)
		{
			Local0 = Buffer (0x15) { 0x43, 0x58, 0, 0, 0xaa, 0xff }
			If (!ENAB || (ObjectType (Arg0) != 3)) { Return (Local0) }
			If (SizeOf (Arg0) != 0x15) { Return (Local0) }
			If ((Mid (Arg0, 0, 7) == Buffer () {
				0x43, 0x58, 0x7a, 0, 0, 0xbb, 0xaa })) {
				PMEN = One
				Return (Buffer (0x15) { 0x43, 0x58, 0x7a, 0, 0xaa, 0xdd, 0xcc })
			}
#if CONFIG(NP350V5C_BATTERY_LIMIT)
			/* Galaxy Book power command E9: GET 91, SET 90.
			 * Linux maps 100% (no cap) to zero. Reject all other levels.
			 */
			If (!PMEN || (Mid (Arg0, 0, 7) != Buffer () {
				0x43, 0x58, 0x7a, 0, 0, 0x82, 0xe9 })) { Return (Local0) }
			If (Mid (Arg0, 9, 12) != Buffer (12) {}) { Return (Local0) }
			Local1 = DerefOf (Arg0 [7])
			Local2 = DerefOf (Arg0 [8])
			Local3 = Arg0
			Local3 [4] = 0xaa
			If ((Local1 == 0x91) && !Local2) {
				Local4 = \_SB.PCI0.PEGP.DEV0.BCTL (2)
				If (Local4 > One) { Return (Local0) }
				Local3 [7] = Local4 * 80
				Return (Local3)
			}
			If ((Local1 == 0x90) && ((Local2 == Zero) || (Local2 == 80))) {
				Local4 = (Local2 == 80) & One
				If (\_SB.PCI0.PEGP.DEV0.BCTL (Local4) == Local4) {
					Return (Local3)
				}
			}
#endif
			Return (Local0)
		}

		/* FCTL releases the shared ATPX index lock before each sleep. */
		Method (FACK, 1, Serialized)
		{
			Local0 = 20
			While (Local0) {
				Sleep (50)
				Local1 = \_SB.PCI0.PEGP.DEV0.FCTL (2)
				If (Local1 == Arg0) { Return (One) }
				If (Local1 == 0xff) { Break }
				Local0--
			}
			Return (Zero)
		}

		Method (CSXI, 1, Serialized)
		{
			Local0 = Buffer (0x100) { 0x43, 0x58, 0x91, 0, 0xaa, 0xff }
			If (!ENAB || !PMEN || (ObjectType (Arg0) != 3)) { Return (Local0) }
			If (SizeOf (Arg0) != 0x100) { Return (Local0) }
			If (Mid (Arg0, 0, 5) != Buffer () { 0x43, 0x58, 0x91, 0, 0 }) {
				Return (Local0)
			}
			If ((Mid (Arg0, 5, 16) != PGID) || (DerefOf (Arg0 [21]) != 0x51)) {
				Return (Local0)
			}
			Local1 = DerefOf (Arg0 [22])
			Local2 = Arg0
			Local2 [4] = 0xaa
			If (Local1 == One) {
				Local2 [23] = 2
				Local2 [24] = Zero /* Optimized */
				Local2 [25] = 0x0a /* Low Noise */
				Return (Local2)
			}
			If ((Local1 != 2) && (Local1 != 3)) { Return (Local0) }
			Local3 = \_SB.PCI0.PEGP.DEV0.FCTL (2)
			If (Local3 > One) { Return (Local0) }
			If (Local1 == 2) {
				Local2 [23] = Local3 * 0x0a
				Return (Local2)
			}
			Local4 = DerefOf (Arg0 [23])
			If ((Local4 != Zero) && (Local4 != 0x0a)) { Return (Local0) }
			Local4 = (Local4 == 0x0a) & One
			If (Local4 == Local3) { Return (Local2) }
			If (\_SB.PCI0.PEGP.DEV0.FCTL (Local4) || !FACK (Local4)) {
				/* Never claim success on a timeout. Try to cancel Quiet. */
				If (Local4) {
					If (!\_SB.PCI0.PEGP.DEV0.FCTL (Zero)) {
						FACK (Zero)
					}
				}
				Return (Local0)
			}
			Return (Local2)
		}
	}
}
