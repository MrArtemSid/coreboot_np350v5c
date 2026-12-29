/* SPDX-License-Identifier: GPL-2.0-only */

Method (_PTS, 1)
{
	If (Arg0 == 3) {
		\_SB.PCI0.LPCB.EC0.S3ST = One
	}
}

Method (_WAK, 1)
{
	If (Arg0 == 3) {
		\_SB.PCI0.LPCB.EC0.S3RM = One
	}

	\PWRS = \_SB.PCI0.LPCB.EC0.ADPT
	Notify (\_SB.PCI0.LPCB.EC0.AC, 0x80)
	Notify (\_SB.PCI0.LPCB.EC0.BATX, 0x80)
	Notify (\_SB.LID0, 0x80)
	Return (Package () { 0, 0 })
}
