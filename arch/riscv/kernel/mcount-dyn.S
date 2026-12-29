/* SPDX-License-Identifier: GPL-2.0 */
/* Copyright (C) 2017 Andes Technology Corporation */

#include <linux/init.h>
#include <linux/linkage.h>
#include <linux/export.h>
#include <asm/asm.h>
#include <asm/csr.h>
#include <asm/unistd.h>
#include <asm/thread_info.h>
#include <asm/asm-offsets.h>
#include <asm/ftrace.h>

	.text

#define ABI_SIZE_ON_STACK	80
#define ABI_A0			0
#define ABI_A1			8
#define ABI_A2			16
#define ABI_A3			24
#define ABI_A4			32
#define ABI_A5			40
#define ABI_A6			48
#define ABI_A7			56
#define ABI_T0			64
#define ABI_RA			72

	.macro SAVE_ABI
	addi	sp, sp, -ABI_SIZE_ON_STACK

	REG_S	a0, ABI_A0(sp)
	REG_S	a1, ABI_A1(sp)
	REG_S	a2, ABI_A2(sp)
	REG_S	a3, ABI_A3(sp)
	REG_S	a4, ABI_A4(sp)
	REG_S	a5, ABI_A5(sp)
	REG_S	a6, ABI_A6(sp)
	REG_S	a7, ABI_A7(sp)
	REG_S	t0, ABI_T0(sp)
	REG_S	ra, ABI_RA(sp)
	.endm

	.macro RESTORE_ABI
	REG_L	a0, ABI_A0(sp)
	REG_L	a1, ABI_A1(sp)
	REG_L	a2, ABI_A2(sp)
	REG_L	a3, ABI_A3(sp)
	REG_L	a4, ABI_A4(sp)
	REG_L	a5, ABI_A5(sp)
	REG_L	a6, ABI_A6(sp)
	REG_L	a7, ABI_A7(sp)
	REG_L	t0, ABI_T0(sp)
	REG_L	ra, ABI_RA(sp)

	addi	sp, sp, ABI_SIZE_ON_STACK
	.endm

/**
* SAVE_ABI_REGS - save regs against the ftrace_regs struct
*
* After the stack is established,
*
* 0(sp) stores the PC of the traced function which can be accessed
* by &(fregs)->epc in tracing function.
*
* 8(sp) (or 16(sp) for cheri) stores the function return address (i.e. parent
* IP) that can be accessed by &(fregs)->ra in tracing function.
*
* The other regs are saved at the respective location and accessed
* by the respective ftrace_regs member.
*
* Here is the layout of stack for your reference.
*
* PT_SIZE_ON_STACK  ->  +++++++++
*                       + ..... +
*                       + a0-a7 + --++++-> ftrace_caller saved
*                       + t1    + --++++-> direct tramp address
*                       + s0    + --+ // frame pointer
*                       + sp    +   +
*                       + ra    + --+ // parent IP
*               sp  ->  + epc   + --+ // PC
*                       +++++++++
**/
	.macro SAVE_ABI_REGS
	CINSN(addi)	sp, sp, -FREGS_SIZE_ON_STACK
	CREG_S	t0,  FREGS_EPC(sp)
	CREG_S	x1,  FREGS_RA(sp)
#ifdef HAVE_FUNCTION_GRAPH_FP_TEST
	CREG_S	x8,  FREGS_S0(sp)
#endif
	CREG_S	x6,  FREGS_T1(sp)
#ifdef CONFIG_CC_IS_CLANG
	CREG_S	x7,  FREGS_T2(sp)
	CREG_S	x28, FREGS_T3(sp)
	CREG_S	x29, FREGS_T4(sp)
	CREG_S	x30, FREGS_T5(sp)
	CREG_S	x31, FREGS_T6(sp)
#endif
	// save the arguments
	CREG_S	x10, FREGS_A0(sp)
	CREG_S	x11, FREGS_A1(sp)
	CREG_S	x12, FREGS_A2(sp)
	CREG_S	x13, FREGS_A3(sp)
	CREG_S	x14, FREGS_A4(sp)
	CREG_S	x15, FREGS_A5(sp)
	CREG_S	x16, FREGS_A6(sp)
	CREG_S	x17, FREGS_A7(sp)
	CINSN(mv)	a0, sp
	CINSN(addi)	a0, a0, FREGS_SIZE_ON_STACK
	CREG_S	a0, FREGS_SP(sp)	// Put original SP on stack
	.endm

	.macro RESTORE_ABI_REGS
	CREG_L	t0, FREGS_EPC(sp)
	CREG_L	x1, FREGS_RA(sp)
#ifdef HAVE_FUNCTION_GRAPH_FP_TEST
	CREG_L	x8, FREGS_S0(sp)
#endif
	CREG_L	x6,  FREGS_T1(sp)
#ifdef CONFIG_CC_IS_CLANG
	CREG_L	x7,  FREGS_T2(sp)
	CREG_L	x28, FREGS_T3(sp)
	CREG_L	x29, FREGS_T4(sp)
	CREG_L	x30, FREGS_T5(sp)
	CREG_L	x31, FREGS_T6(sp)
#endif
	// restore the arguments
	CREG_L	x10, FREGS_A0(sp)
	CREG_L	x11, FREGS_A1(sp)
	CREG_L	x12, FREGS_A2(sp)
	CREG_L	x13, FREGS_A3(sp)
	CREG_L	x14, FREGS_A4(sp)
	CREG_L	x15, FREGS_A5(sp)
	CREG_L	x16, FREGS_A6(sp)
	CREG_L	x17, FREGS_A7(sp)

	CINSN(addi)	sp, sp, FREGS_SIZE_ON_STACK
	.endm

	.macro PREPARE_ARGS
	CINSN(addi)	a0, t0, -MCOUNT_JALR_SIZE	// ip (callsite's jalr insn)
#ifdef CONFIG_DYNAMIC_FTRACE_WITH_CALL_OPS
	CINSN(mv)	a1, ra			// parent_ip
	CREG_L	a2, FTRACE_CALLER_OP(t0)	// op
	CREG_L	ra, FTRACE_OPS_FUNC(a2)	// op->func
#else
	CINSN(la)	a1, function_trace_op
	CREG_L	a2, 0(a1)		// op
	CINSN(mv)	a1, ra		// parent_ip
#endif
	CINSN(mv)	a3, sp		// regs
	.endm

SYM_FUNC_START(ftrace_caller)
#ifdef CONFIG_DYNAMIC_FTRACE_WITH_CALL_OPS

	/*
	 * When CALL_OPS is enabled (2, 4 or 8) nops [8B or 16B] are placed
	 * before the function entry, these are later overwritten with the
	 * pointer/capability of the associated struct ftrace_ops.
	 *
	 * -8 / -16: &ftrace_ops of the associated tracer function.
	 *<ftrace enable>:
	 *  0: auipc  t0/ra, 0x?
	 *  4: jalr   t0/ra, ?(t0/ra)
	 *
	 * -8 / -16: &ftrace_nop_ops
	 *<ftrace disable>:
	 *  0: nop
	 *  4: nop
	 *
	 * t0 is set to ip+8 after the jalr is executed at the callsite, so we
	 * find the associated op at t0-16 (non-cheri) or t0-24 (cheri).
	 */
#ifdef CONFIG_CHERI_KERNEL
	/*
	 * t0 is sealed, it can't be used for reading the ops struct.
	 * Create new capability with t0's address and pcc's permissions
	 * (assuming pcc grants read permission and covers the data sections).
	 * Use t1 as temp register for this "unsealing". llvm may use ct2-ct6
	 * for function parameters, see commit f8693f6dffcd ("riscv: ftrace:
	 * support fastcc in Clang for WITH_ARGS").
	 */
	auipc t1, 0
	yaddrw t0, t1, t0
#endif
	CREG_L t1, FTRACE_CALLER_OP(t0)

#ifdef CONFIG_DYNAMIC_FTRACE_WITH_DIRECT_CALLS
	/*
	 * If the op has a direct call, handle it immediately without
	 * saving/restoring registers.
	 */
	CREG_L	t1, FTRACE_OPS_DIRECT_CALL(t1)
	bnez	t1, ftrace_caller_direct
#endif
#endif
	SAVE_ABI_REGS
	PREPARE_ARGS

#ifdef CONFIG_DYNAMIC_FTRACE_WITH_CALL_OPS
	jalr	0(ra)
#else
SYM_INNER_LABEL(ftrace_call, SYM_L_GLOBAL)
#ifdef CONFIG_CHERI_KERNEL
	CINSN(la) ra, ftrace_call_dest
	CREG_L ra, 0(ra)
#else
	REG_L   ra, ftrace_call_dest
#endif
	jalr	ra, 0(ra)
#endif
	RESTORE_ABI_REGS
#if defined(CONFIG_DYNAMIC_FTRACE_WITH_CALL_OPS) && defined(CONFIG_DYNAMIC_FTRACE_WITH_DIRECT_CALLS)
	bnez	t1, ftrace_caller_direct
#endif
	jr	t0
#if defined(CONFIG_DYNAMIC_FTRACE_WITH_CALL_OPS) && defined(CONFIG_DYNAMIC_FTRACE_WITH_DIRECT_CALLS)
SYM_INNER_LABEL(ftrace_caller_direct, SYM_L_LOCAL)
	jr	t1
#endif
SYM_FUNC_END(ftrace_caller)

#ifdef CONFIG_DYNAMIC_FTRACE_WITH_DIRECT_CALLS
/*
 * use SYM_FUNC_... to get an executable capability
 *
 * when objtool adds support for risc-v stack frame checking, we have to skip
 * such checks by setting STACK_FRAME_NON_STANDARD(ftrace_stub_direct_tramp)
 */
SYM_FUNC_START(ftrace_stub_direct_tramp)
	jr	t0
SYM_FUNC_END(ftrace_stub_direct_tramp)
#endif /* CONFIG_DYNAMIC_FTRACE_WITH_DIRECT_CALLS */
