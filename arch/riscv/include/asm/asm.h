/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * Copyright (C) 2015 Regents of the University of California
 */

#ifndef _ASM_RISCV_ASM_H
#define _ASM_RISCV_ASM_H

#include "asm/cherimap.h"

#ifdef __ASSEMBLER__
#define __ASM_STR(x)	x
#else
#define __ASM_STR(x)	#x
#endif

#ifdef CONFIG_AS_HAS_INSN
#define ASM_INSN_I(__x) ".insn " __x
#else
#define ASM_INSN_I(__x) ".4byte " __x
#endif

#if __riscv_xlen == 64
#define __REG_SEL(a, b)	__ASM_STR(a)
#elif __riscv_xlen == 32
#define __REG_SEL(a, b)	__ASM_STR(b)
#else
#error "Unexpected __riscv_xlen"
#endif

#define REG_L		__REG_SEL(ld, lw)
#define REG_S		__REG_SEL(sd, sw)
#define REG_SC		__REG_SEL(sc.d, sc.w)
#define REG_AMOSWAP_AQ	__REG_SEL(amoswap.d.aq, amoswap.w.aq)
#define REG_ASM		__REG_SEL(.dword, .word)
#define SZREG		__REG_SEL(8, 4)
#define LGREG		__REG_SEL(3, 2)
#define SRLI		__REG_SEL(srliw, srli)

#ifdef CONFIG_CHERI_KERNEL

#define CREG_L		__ASM_STR(ly)
#define CREG_S		__ASM_STR(sy)
#define CREG_ASM	__REG_SEL(.chericap, .dword)
#define CSZREG		__REG_SEL(16, 8)
#define CLGREG		__REG_SEL(4, 3)
#define PTRC		"C"

#else

#define CREG_L		REG_L
#define CREG_S		REG_S
#define CREG_ASM	REG_ASM
#define CSZREG		SZREG
#define CLGREG		LGREG
#define PTRC		"r"

#endif

#if __SIZEOF_POINTER__ == 16
#ifdef __ASSEMBLER__
#define RISCV_PTR		.chericap
#define RISCV_PTRADDR		.dword
#define RISCV_SZPTR		16
#define RISCV_LGPTR		4
#else
#define RISCV_PTR		".chericap"
#define RISCV_PTRADDR		".dword"
#define RISCV_SZPTR		"16"
#define RISCV_LGPTR		"4"
#endif
#elif __SIZEOF_POINTER__ == 8
#ifdef __ASSEMBLER__
#define RISCV_PTR		.dword
#define RISCV_PTRADDR		.dword
#define RISCV_SZPTR		8
#define RISCV_LGPTR		3
#else
#define RISCV_PTR		".dword"
#define RISCV_PTRADDR		".dword"
#define RISCV_SZPTR		"8"
#define RISCV_LGPTR		"3"
#endif
#elif __SIZEOF_POINTER__ == 4
#ifdef __ASSEMBLER__
#define RISCV_PTR		.word
#define RISCV_PTRADDR		.word
#define RISCV_SZPTR		4
#define RISCV_LGPTR		2
#else
#define RISCV_PTR		".word"
#define RISCV_PTRADDR		".word"
#define RISCV_SZPTR		"4"
#define RISCV_LGPTR		"2"
#endif
#else
#error "Unexpected __SIZEOF_POINTER__"
#endif

#if (__SIZEOF_INT__ == 4)
#define RISCV_INT		__ASM_STR(.word)
#define RISCV_SZINT		__ASM_STR(4)
#define RISCV_LGINT		__ASM_STR(2)
#else
#error "Unexpected __SIZEOF_INT__"
#endif

#if (__SIZEOF_SHORT__ == 2)
#define RISCV_SHORT		__ASM_STR(.half)
#define RISCV_SZSHORT		__ASM_STR(2)
#define RISCV_LGSHORT		__ASM_STR(1)
#else
#error "Unexpected __SIZEOF_SHORT__"
#endif

#ifdef __ASSEMBLER__
#include <asm/asm-offsets.h>

/* Common assembly source macros */

/*
 * NOP sequence
 */
.macro	nops, num
	.rept	\num
	nop
	.endr
.endm

#ifdef CONFIG_SMP
.macro asm_per_cpu dst sym tmp
	lw    \tmp, TASK_TI_CPU_NUM(tp)
	slli  \tmp, \tmp, LGREG
#ifdef CONFIG_CHERI_KERNEL
	lgy   \dst, __per_cpu_offset
#else
	la    \dst, __per_cpu_offset
#endif
	CINSN(add)   \dst, \dst, \tmp
	/* tmp = __per_cpu_offset[our cpu] */
	REG_L \tmp, 0(\dst)
#ifdef CONFIG_CHERI_KERNEL
	/*
	 * Build the following result capability
	 *     address = address(sym) + __per_cpu_offset[our cpu]
	 *     permissions = permissions(sym)
	 *     len of valid range = len(sym)
	 *     base = address(result)
	 *
	 * Please note that the C implementation of this_cpu_ptr sets base =
	 * base(sym) + __per_cpu_offset[our cpu]. Doing this in assembler would
	 * require a second tmp register.
	 *
	 * For cheri, sym must be a capability. We have to use lgy to load
	 * sym's address and metadata. lgy is translated into auipcc + lc.
	 * lly \dst, \sym would be translated into auipcc + yadd,
	 * we'd get a capability with sym's address and pcc's metadata.
	 */
	lgy    \dst, \sym

	/*
	 * address(dst) = address(sym) + __per_cpu_offset[our cpu]
	 * This may clear the tag if the address is unrepresentable.
	 */
	yadd   \dst, \dst, \tmp

	/* set base and length of valid range */
	lgy    \tmp, \sym
	ylenr  \tmp, \tmp
	ybndsw \dst, \dst, \tmp

	/* Set the tag again, authorized by kernel_data_cap */
	lly    \tmp, kernel_data_cap
	ly     \tmp, 0(\tmp)
	ybld   \dst, \tmp, \dst
#else
	la    \dst, \sym
	add   \dst, \dst, \tmp
#endif
.endm
#else /* CONFIG_SMP */
.macro asm_per_cpu dst sym tmp
#ifdef CONFIG_CHERI_KERNEL
	lgy   \dst, \sym
#else
	la    \dst, \sym
#endif
.endm
#endif /* CONFIG_SMP */

.macro load_per_cpu dst ptr tmp
	asm_per_cpu \dst \ptr \tmp
#ifdef CONFIG_CHERI_KERNEL
	CREG_L \dst, 0(\dst)
#else
	REG_L \dst, 0(\dst)
#endif
.endm

#ifdef CONFIG_SHADOW_CALL_STACK
/* gp is used as the shadow call stack pointer instead */
.macro load_global_pointer
.endm
#else
/* load __global_pointer to gp */
.macro load_global_pointer
.option push
.option norelax
#ifdef CONFIG_CHERI_KERNEL
	/* CHERI does not use the global pointer. Load it with zero. */
	ymv gp, zero
#else
	la gp, __global_pointer$
#endif
.option pop
.endm
#endif /* CONFIG_SHADOW_CALL_STACK */

	/* save all GPs except x1 ~ x5 */
	.macro save_from_x6_to_x31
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
	.endm

	/* restore all GPs except x1 ~ x5 */
	.macro restore_from_x6_to_x31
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

/* Annotate a function as being unsuitable for kprobes. */
#ifdef CONFIG_KPROBES
#define ASM_NOKPROBE(name)				\
	.pushsection "_kprobe_blacklist", "aw";		\
	RISCV_PTR name;					\
	.popsection
#else
#define ASM_NOKPROBE(name)
#endif

#endif /* __ASSEMBLER__ */

#endif /* _ASM_RISCV_ASM_H */
