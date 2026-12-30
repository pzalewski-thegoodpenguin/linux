/* SPDX-License-Identifier: GPL-2.0+ */
/*
 * Author: Patrick Stählin <me@packi.ch>
 */
#include <linux/linkage.h>

#include <asm/asm.h>
#include <asm/asm-offsets.h>

	.text
	.altmacro

	.macro save_all_base_regs
	CREG_S x1,  PT_RA(sp)
	CREG_S x3,  PT_GP(sp)
	CREG_S x4,  PT_TP(sp)
	CREG_S x5,  PT_T0(sp)
	CREG_S x6,  PT_T1(sp)
	CREG_S x7,  PT_T2(sp)
	CREG_S x8,  PT_S0(sp)
	CREG_S x9,  PT_S1(sp)
	CREG_S x10, PT_A0(sp)
	CREG_S x11, PT_A1(sp)
	CREG_S x12, PT_A2(sp)
	CREG_S x13, PT_A3(sp)
	CREG_S x14, PT_A4(sp)
	CREG_S x15, PT_A5(sp)
	CREG_S x16, PT_A6(sp)
	CREG_S x17, PT_A7(sp)
	CREG_S x18, PT_S2(sp)
	CREG_S x19, PT_S3(sp)
	CREG_S x20, PT_S4(sp)
	CREG_S x21, PT_S5(sp)
	CREG_S x22, PT_S6(sp)
	CREG_S x23, PT_S7(sp)
	CREG_S x24, PT_S8(sp)
	CREG_S x25, PT_S9(sp)
	CREG_S x26, PT_S10(sp)
	CREG_S x27, PT_S11(sp)
	CREG_S x28, PT_T3(sp)
	CREG_S x29, PT_T4(sp)
	CREG_S x30, PT_T5(sp)
	CREG_S x31, PT_T6(sp)
	/* save original sp */
	CINSN(addi) a0, sp, PT_SIZE_ON_STACK
	CREG_S a0, PT_SP(sp)
	.endm

	.macro restore_all_base_regs
	CREG_L x3,  PT_GP(sp)
	CREG_L x4,  PT_TP(sp)
	CREG_L x5,  PT_T0(sp)
	CREG_L x6,  PT_T1(sp)
	CREG_L x7,  PT_T2(sp)
	CREG_L x8,  PT_S0(sp)
	CREG_L x9,  PT_S1(sp)
	CREG_L x10, PT_A0(sp)
	CREG_L x11, PT_A1(sp)
	CREG_L x12, PT_A2(sp)
	CREG_L x13, PT_A3(sp)
	CREG_L x14, PT_A4(sp)
	CREG_L x15, PT_A5(sp)
	CREG_L x16, PT_A6(sp)
	CREG_L x17, PT_A7(sp)
	CREG_L x18, PT_S2(sp)
	CREG_L x19, PT_S3(sp)
	CREG_L x20, PT_S4(sp)
	CREG_L x21, PT_S5(sp)
	CREG_L x22, PT_S6(sp)
	CREG_L x23, PT_S7(sp)
	CREG_L x24, PT_S8(sp)
	CREG_L x25, PT_S9(sp)
	CREG_L x26, PT_S10(sp)
	CREG_L x27, PT_S11(sp)
	CREG_L x28, PT_T3(sp)
	CREG_L x29, PT_T4(sp)
	CREG_L x30, PT_T5(sp)
	CREG_L x31, PT_T6(sp)
	.endm

SYM_CODE_START(arch_rethook_trampoline)
	CINSN(addi) sp, sp, -(PT_SIZE_ON_STACK)
	save_all_base_regs

	CINSN(mv) a0, sp /* pt_regs */

	call arch_rethook_trampoline_callback

	/* use the result as the return-address */
	CINSN(mv) ra, a0

	restore_all_base_regs
	CINSN(addi) sp, sp, PT_SIZE_ON_STACK

	ret
SYM_CODE_END(arch_rethook_trampoline)
