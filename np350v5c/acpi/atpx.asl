/* SPDX-License-Identifier: GPL-2.0-only */

/* Use a word access so Link Status is not written back. */
Scope (\_SB.PCI0.PEGP)
{
	OperationRegion (PXLC, PCI_Config, PEG_LINK_CONTROL, 2)
	Field (PXLC, WordAcc, NoLock, Preserve) {
		, 4,
		PLDI, 1
	}

	/* PEG link state and analog front end, relative to 00:01.0. */
	OperationRegion (PXLS, PCI_Config, 0x214, 4)
	Field (PXLS, DWordAcc, NoLock, Preserve) {
		, 16,
		PLST, 4
	}
	OperationRegion (PXAF, PCI_Config, PEG_AFE, 4)
	Field (PXAF, DWordAcc, NoLock, Preserve) {
		, 4,
		PAFS, 2
	}
}

Scope (\_SB.PCI0.PEGP.DEV0)
{
	OperationRegion (PXPC, PCI_Config, 0, DGPU_LINK_CONTROL + 2)
	Field (PXPC, DWordAcc, NoLock, Preserve) {
		PVID, 32,
		Offset (0x2c),
		PSID, 32,
		Offset (DGPU_SSID_SHADOW),
		PWID, 32
	}
	Field (PXPC, WordAcc, NoLock, Preserve) {
		Offset (0x04),
		PCMD, 16,
		Offset (DGPU_PM_CONTROL),
		PMST, 2,
#if CONFIG(NP350V5C_EXPERIMENTAL_ATPX)
		Offset (DGPU_DEVICE_STATUS),
		, 5,
		PTRP, 1,
#endif
		Offset (DGPU_LINK_CONTROL),
		PLCT, 16
	}

	/* KB9012 indexed I/O. The high address byte goes to 0xfd61 first. */
	OperationRegion (PXIO, SystemIO, 0xfd61, 3)
	Field (PXIO, ByteAcc, Lock, Preserve) {
		PEHI, 8,
		PELO, 8,
		PECD, 8
	}
#if CONFIG(NP350V5C_EC_PROFILE)
	/* Protect the entire index/data sequence, not just individual bytes. */
	Mutex (ECLK, 0)
#endif

	External (\_SB.PCI0.PEGP.DEV0.PXOK, IntObj)
#if CONFIG(NP350V5C_EXPERIMENTAL_ATPX)
#define EXPECTED_GPU PXOK
#else
#define EXPECTED_GPU CHELSEA_ID
#endif
	Name (POFF, Zero)
	Name (PSAV, Zero)
	Name (LSAV, Zero)

	/* Bit 2 tells the EC that the GPU has no power. Restore the idle index. */
	Method (PXEC, 1, Serialized)
	{
		If (!CondRefOf (PXOK)) {
			Return (0xff)
		}
#if CONFIG(NP350V5C_EC_PROFILE)
		If (Acquire (ECLK, 100)) {
			Return (0xff)
		}
#endif
		PEHI = 0xf7
		PELO = 0x8f
		Local0 = PECD
		If ((Local0 != 0xff) && (Arg0 <= One)) {
			PECD = (Local0 & 0xfb) | (Arg0 << 2)
			Local0 = PECD
		}
		PEHI = 0xf4
		PELO = 0x23
#if CONFIG(NP350V5C_EC_PROFILE)
		Release (ECLK)
#endif
		Return (Local0)
	}

	Method (PXDN, 0, Serialized)
	{
		If (!CondRefOf (PXOK)) {
			Return (One)
		}
		If (POFF) {
			/* POFF also keeps the saved state for a retry after an incomplete ON. */
			If (GP54 || GP50) {
				Return (One)
			}
			Return (Zero)
		}

		/* Never drop the link while the GPU can initiate DMA. */
		If (GP67 || !GP54 || !GP17 || !GP50 || PLDI || PAFS) {
			Return (One)
		}
#if CONFIG(NP350V5C_EXPERIMENTAL_ATPX)
		If ((PVID != EXPECTED_GPU) || (PCMD & 4)) {
			Return (One)
		}
		/* Linux radeon may leave Thames in D0 for legacy ATPX. */
		Local2 = PMST
		If (PXOK == THAMES_ID) {
			If (((Local2 != 3) && (Local2 != Zero)) || PTRP ||
			    (PSID != SAMSUNG_SSID) || (PWID != SAMSUNG_SSID)) {
				Return (One)
			}
		} ElseIf (Local2 != 3) {
			Return (One)
		}
#else
		If ((PVID != EXPECTED_GPU) || (PCMD & 4) || (PMST != 3)) {
			Return (One)
		}
#endif
		Local0 = PLCT
		Local1 = PSID
		If ((Local0 == 0xffff) || (Local1 == 0xffffffff) || (PXEC (2) & 4)) {
			Return (One)
		}
		LSAV = Local0 & 0x43
		PSAV = Local1

		PLDI = One
		Local0 = 100
		While (PLST && Local0) {
			Sleep (1)
			Local0--
		}
		If (PLST || !PLDI) {
			PLDI = Zero
			Return (One)
		}
		PAFS = 2
		If (PAFS != 2) {
			PAFS = Zero
			PLDI = Zero
			Return (One)
		}
		GP50 = Zero
		If (GP50) {
			PAFS = Zero
			PLDI = Zero
			Return (One)
		}
		GP54 = Zero
		POFF = One
		If (GP54) {
			PXUP ()
			Return (One)
		}
		Local0 = PXEC (One)
		If ((Local0 == 0xff) || !(Local0 & 4)) {
			PXUP ()
			Return (One)
		}
		Return (Zero)
	}

	Method (PXUP, 0, Serialized)
	{
		If (!CondRefOf (PXOK)) {
			Return (One)
		}
		If (!POFF) {
			Return (Zero)
		}
		If (GP67) {
			Return (One)
		}

		/* S3 may already have powered and trained the device. */
		If (!GP54 || !GP50) {
			GP50 = Zero
			GP54 = One
			Sleep (300)
			If (!GP17 || !GP54) {
				GP54 = Zero
				Return (One)
			}
			GP50 = One
			Sleep (100)
		}
		If (!GP17 || !GP54 || !GP50) {
			Return (One)
		}
		PAFS = Zero
		PLDI = Zero

		/* Do not access endpoint config space until PEG is up. */
		Local2 = 0xffff
		Local0 = 500
		While (Local0) {
			Local1 = PLST
			If ((Local1 >= 7) && (Local1 != 0x0f)) {
				If (PVID == EXPECTED_GPU) {
					Local2 = PLCT
					If (Local2 != 0xffff) {
						Break
					}
				}
			}
			Sleep (1)
			Local0--
		}
		/* Leave power applied on timeout so a later ON can retry. */
		If (!Local0) {
			Return (One)
		}
		If (PSAV) {
			PWID = PSAV
#if CONFIG(NP350V5C_EXPERIMENTAL_ATPX)
			If ((PXOK == THAMES_ID) && (PWID != PSAV)) {
				Return (One)
			}
#endif
		}
		PLCT = (Local2 & 0xffbc) | LSAV
		If (PXEC (Zero) & 4) {
			Return (One)
		}
		POFF = Zero
		Return (Zero)
	}

	/* The board SSDT publishes GFX0.ATPX only for the matching PCI topology. */
	Method (PXCL, 2, Serialized)
	{
		If (Arg0 == Zero) {
			/* Version 1, parameters and power control only. */
			Return (Buffer () { 8, 0, 1, 0, 3, 0, 0, 0 })
		}
		If (Arg0 == One) {
			/* Dynamic PX, no fixed mux. */
			Return (Buffer () { 10, 0, 0xff, 7, 0, 0, 0x80, 2, 0, 0 })
		}
		If ((Arg0 != 2) || (ObjectType (Arg1) != 3)) {
			Return (One)
		}
		If (SizeOf (Arg1) != 3) {
			Return (One)
		}
		If ((DerefOf (Arg1 [0]) != 3) || DerefOf (Arg1 [1])) {
			Return (One)
		}
		Local0 = DerefOf (Arg1 [2])
		If (Local0 == Zero) {
			Return (PXDN ())
		}
		If (Local0 == One) {
			Return (PXUP ())
		}
		Return (One)
	}
#undef EXPECTED_GPU
}
