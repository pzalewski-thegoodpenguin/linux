/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * Copyright (C) 2013 Regents of the University of California
 */


#include <linux/linkage.h>
#include <asm/asm.h>

/* void *memset(void *, int, size_t) */
SYM_FUNC_START(__memset)
	CINSN(mv) t0, a0  /* Preserve return value */

	/* Defer to byte-oriented fill for small sizes */
#ifndef CONFIG_CHERI_KERNEL
	sltiu a3, a2, 16
#else
	sltiu a3, a2, 2*CSZREG
#endif
	bnez a3, 4f

	/*
	 * Round to nearest CSZREG-aligned address
	 * greater than or equal to start address

	 * CSZREG is equal to XLEN on Non-CHERI system
	 * CSZREG is equal to YLEN on CHERI system
	 */
	addi a3, t0, CSZREG-1
	andi a3, a3, ~(CSZREG-1)
	beq a3, t0, 2f  /* Skip if already aligned */
	/* Handle initial misalignment */
	sub a4, a3, t0
1:
	sb a1, 0(t0)
	CINSN(addi) t0, t0, 1
	bltu t0, a3, 1b
	sub a2, a2, a4  /* Update count */

2: /* Duff's device with 32 CSZREG stores per iteration */
	/* Broadcast value into all bytes */
	andi a1, a1, 0xff
	slli a3, a1, 8
	or a1, a3, a1
	slli a3, a1, 16
	or a1, a3, a1
#ifdef CONFIG_64BIT
	slli a3, a1, 32
	or a1, a3, a1
#endif
#ifdef CONFIG_CHERI_KERNEL
	yhiw a1, a1, a1
#endif

	/* Calculate end address */
	andi a4, a2, ~(CSZREG-1)
	add a3, t0, a4

	andi a4, a4, 31*CSZREG  /* Calculate remainder */
	beqz a4, 3f            /* Shortcut if no remainder */
	neg a4, a4
	addi a4, a4, 32*CSZREG  /* Calculate initial offset */

	/* Adjust start address with offset */
#ifndef CONFIG_CHERI_KERNEL
	sub t0, t0, a4
#else
	neg a5, a4
	CINSN(add) t0, t0, a5
#endif

	/* Jump into loop body */
	/* Assumes 32-bit instruction lengths */
#ifndef CONFIG_CHERI_KERNEL
	la a5, 3f
#else
	lly a5, 3f
#endif

#ifndef CONFIG_CHERI_KERNEL
#ifdef CONFIG_64BIT
	srli a4, a4, 1
#endif
#else
#ifdef CONFIG_64BIT
	srli a4, a4, 2
#else
	srli a4, a4, 1
#endif
#endif
	CINSN(add) a5, a5, a4
	jr a5
3:
	CREG_S a1,        0(t0)
	CREG_S a1,    CSZREG(t0)
	CREG_S a1,  2*CSZREG(t0)
	CREG_S a1,  3*CSZREG(t0)
	CREG_S a1,  4*CSZREG(t0)
	CREG_S a1,  5*CSZREG(t0)
	CREG_S a1,  6*CSZREG(t0)
	CREG_S a1,  7*CSZREG(t0)
	CREG_S a1,  8*CSZREG(t0)
	CREG_S a1,  9*CSZREG(t0)
	CREG_S a1, 10*CSZREG(t0)
	CREG_S a1, 11*CSZREG(t0)
	CREG_S a1, 12*CSZREG(t0)
	CREG_S a1, 13*CSZREG(t0)
	CREG_S a1, 14*CSZREG(t0)
	CREG_S a1, 15*CSZREG(t0)
	CREG_S a1, 16*CSZREG(t0)
	CREG_S a1, 17*CSZREG(t0)
	CREG_S a1, 18*CSZREG(t0)
	CREG_S a1, 19*CSZREG(t0)
	CREG_S a1, 20*CSZREG(t0)
	CREG_S a1, 21*CSZREG(t0)
	CREG_S a1, 22*CSZREG(t0)
	CREG_S a1, 23*CSZREG(t0)
	CREG_S a1, 24*CSZREG(t0)
	CREG_S a1, 25*CSZREG(t0)
	CREG_S a1, 26*CSZREG(t0)
	CREG_S a1, 27*CSZREG(t0)
	CREG_S a1, 28*CSZREG(t0)
	CREG_S a1, 29*CSZREG(t0)
	CREG_S a1, 30*CSZREG(t0)
	CREG_S a1, 31*CSZREG(t0)
	CINSN(addi) t0, t0, 32*CSZREG
	bltu t0, a3, 3b
	andi a2, a2, CSZREG-1  /* Update count */

4:
	/* Handle trailing misalignment */
	beqz a2, 6f
	add a3, t0, a2
5:
	sb a1, 0(t0)
	CINSN(addi) t0, t0, 1
	bltu t0, a3, 5b
6:
	ret
SYM_FUNC_END(__memset)
SYM_FUNC_ALIAS_WEAK(memset, __memset)
SYM_FUNC_ALIAS(__pi_memset, __memset)
SYM_FUNC_ALIAS(__pi___memset, __memset)
