/* SPDX-License-Identifier: GPL-2.0-only */
/*
 * Copyright (c) 2025 Codasip GmbH.
 */

#include <linux/linkage.h>
#include <linux/export.h>
#include <asm/asm.h>
#include <asm/asm-extable.h>
#include <asm/csr.h>
#include <asm/hwcap.h>
#include <asm/alternative-macros.h>
#include <asm/cheri.h>

	.macro fixup op reg addr lbl
100:
	\op \reg, \addr
	_asm_extable	100b, \lbl
	.endm

#ifdef CONFIG_RISCV_CHERI_DEBUG_USER_COPY
/*
 * Special calling conventions:
 * - CSR_SSTATUS.SUM is already enabled.
 * - Preserve a0, a1 and a2
 * - Additionally preserv t6 as this is used by the caller
 *   to store its return address.
 * Avoid use of the stack unless we have to issue a warning.
 */
SYM_FUNC_START(__cheri_check_tags)
	/* Calculate limit */
	add t2, a1, a2
	addi t2, t2, -CSZREG

	/* Align address to capability boundary*/
	addi t1, a1, CSZREG-1
	andi t1, t1, ~(CSZREG-1)
	yaddrw t1, a1, t1

	/* Loop */
.Lcheck_tags_loop:
	bgt t1, t2, .Lcheck_tags_loop_done
	fixup ly t0, (t1), .Lcheck_tags_loop_done
	ytagr t0, t0
	bnez t0, .Lwarn_tags
	yaddi t1, t1, CSZREG
	j .Lcheck_tags_loop
.Lcheck_tags_loop_done:

	/* Success */
	ret

.Lwarn_tags:
	yaddi sp, sp, -5*CSZREG
	sy a0, (sp)
	sy a1, CSZREG(sp)
	sy a2, 2*CSZREG(sp)
	sy ra, 3*CSZREG(sp)
	sy t6, 4*CSZREG(sp)
	ymv a3, t1
	call do_warn_tags
	ly a0, (sp)
	ly a1, CSZREG(sp)
	ly a2, 2*CSZREG(sp)
	ly ra, 3*CSZREG(sp)
	ly t6, 4*CSZREG(sp)
	yaddi sp, sp, 5*CSZREG
	ret
SYM_FUNC_END(__cheri_check_tags)
#endif

/*
 * NOTE: Must preserve t6 because fallback_scalar_usercopy saves its
 * return address there.
 */
SYM_FUNC_START(__cheri_usercopy_sum_enabled)
	beqz	a2, .Lexit_copy_user
	add	a4, a0, a2

	/*
	 * Clear the C permission on a1 (*from). The data loaded via a1 will
	 * have its tag bit unset, preventing tagged capability
	 * from inadvertently propagating into user space, which could lead to
	 * security vulnerabilities.
	 */
	li	a2, CHERI_PERM_CAP_RW
	ypermc	a1, a1, a2

.Lbyte_copy_until_dest_aligned_forward:
	andi	t0, a0, CSZREG-1
	beqz	t0, 2f
1:
	fixup lbu	t0, 0(a1), .Lexception_fixup
	fixup sb	t0, 0(a0), .Lexception_fixup
	yadd	a1, a1, 1
	yadd	a0, a0, 1
	beq	a0, a4, .Lexit_copy_user
	andi	t0, a0, CSZREG-1
	bnez	t0, 1b
2:
	addi	a5, a4, -(CSZREG-1)
	bgeu	a0, a5, .Ltail_byte_copy_forward

	andi	t0, a1, CSZREG-1
	bnez	t0, .Lmisaligned_fixup_copy_forward

.Lcap_aligned_bulk_copy_forward:
	addi	a5, a4, -(8*CSZREG-1)
	bgeu	a0, a5, .Lcap_aligned_copy_forward
1:
	fixup ly	t0, 0*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	t1, 1*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	t2, 2*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	t3, 3*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	t4, 4*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	t5, 5*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	a3, 6*CSZREG(a1), .Ltail_byte_copy_forward
	fixup ly	a6, 7*CSZREG(a1), .Ltail_byte_copy_forward
	fixup sy	t0, 0*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	t1, 1*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	t2, 2*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	t3, 3*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	t4, 4*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	t5, 5*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	a3, 6*CSZREG(a0), .Ltail_byte_copy_forward
	fixup sy	a6, 7*CSZREG(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, 8*CSZREG
	yadd	a0, a0, 8*CSZREG
	bltu	a0, a5, 1b

	beq	a0, a4, .Lexit_copy_user

.Lcap_aligned_copy_forward:

	addi	a5, a4, -(CSZREG-1)
#ifdef	CONFIG_64BIT
	bgeu	a0, a5, .Ltail_double_word_aligned_copy_forward
#else
	bgeu	a0, a5, .Ltail_word_aligned_copy_forward
#endif
1:
	fixup ly	t0, 0(a1), .Ltail_byte_copy_forward
	fixup sy	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, CSZREG
	yadd	a0, a0, CSZREG
	bltu	a0, a5, 1b

	beq	a0, a4, .Lexit_copy_user

#ifdef	CONFIG_64BIT
.Ltail_double_word_aligned_copy_forward:
	addi	a5, a4, -(8-1)
	bgeu	a0, a5, .Ltail_word_aligned_copy_forward
1:
	fixup ld	t0, 0(a1), .Ltail_byte_copy_forward
	fixup sd	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, 8
	yadd	a0, a0, 8

	beq	a0, a4, .Lexit_copy_user
#endif

.Ltail_word_aligned_copy_forward:
	addi	a5, a4, -(4-1)
	bgeu	a0, a5, .Ltail_half_word_aligned_copy_forward
1:
	fixup lw	t0, 0(a1), .Ltail_byte_copy_forward
	fixup sw	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, 4
	yadd	a0, a0, 4

	beq	a0, a4, .Lexit_copy_user

.Ltail_half_word_aligned_copy_forward:
	addi	a5, a4, -(2-1)
	bgeu	a0, a5, .Ltail_byte_copy_forward
1:
	fixup lhu	t0, 0(a1), .Ltail_byte_copy_forward
	fixup sh	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, 2
	yadd	a0, a0, 2

	beq	a0, a4, .Lexit_copy_user

.Ltail_byte_copy_forward:
	fixup lbu	t0, 0(a1), .Lexception_fixup
	fixup sb	t0, 0(a0), .Lexception_fixup
	yadd	a1, a1, 1
	yadd	a0, a0, 1
	bne	a0, a4, .Ltail_byte_copy_forward

.Lexit_copy_user:
	li	a0, 0
	ret

	/* Exception fixup code */
.Lexception_fixup:
	/* Disable access to user memory */
	sub	a0, a4, a0
	ret

	/*
	 * Optimize misaligned memory copies by using aligned CLEN read/write
	 * instructions. This technique avoids slower unaligned access by
	 * effectively shifting the read data based on the source-destination
	 * address offset to enable aligned CLEN operations.
	 */
.Lmisaligned_fixup_copy_forward:
	andi	t0, a1, SZREG-1
	beqz	t0, .Lcap_misaligned_word_aligned_copy_forward

	addi	a5, a4, -(2*CSZREG-1)
	bgeu	a0, a5, .Ltail_byte_copy_forward

	andi	t2, a1, SZREG-1
	slli	t2, t2, 3
	andi	t4, a1, CSZREG-1
	srli	t4, t4, LGREG

	ymv	a6, a1
	andi	t5, a6, ~(CSZREG-1)
	ybaser	t1, ca6
	bgeu	t5, t1, 2f

	/*
	 * Copy data byte by byte up to the next CLEN-aligned address to
	 * prevent CHERI violations from out-of-bounds accesses on shifted
	 * source capabilities.
	 */
	li	t0, 0
	mv	t3, t2
1:
	fixup lbu	t1, 0(a6), .Ltail_byte_copy_forward
	sll	t1, t1, t3
	or	t0, t0, t1
	yadd	a6, a6, 1
	addi	t3, t3, 8
	andi	a3, a6, SZREG-1
	bnez	a3, 1b

	yhiw	t0, t0, t0
	bnez	t4, .Lmisaligned_fixup_shift_cap_hi

	fixup REG_L	t1, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, SZREG
	yhiw	t0, t0, t1
	j	.Lmisaligned_fixup_shift_cap_low

2:
	yaddrw	a6, a6, t5
	fixup ly	t0, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, CSZREG
	bnez	t4, .Lmisaligned_fixup_shift_cap_hi

	/*
	 * Since capability width shift and logical instructions are
	 * unavailable, we need two separate approaches to correctly shift data
	 * between capabilities: one for shifting data at lower capability, and
	 * one for shifting data at upper capability.
	 *
	 * Case 1:
	 * Fix Misalignment Copy Loop for shifting from lower capability
	 * load_aligned_val = *cap_aligned_load_ptr++;
	 * do {
	 * 	store_aligned_val.lower = (load_aligned_val.lower >> {t2}) |
	 *				(load_aligned_val.upper << {t3});
	 *
	 *	tmp = load_aligned_val.upper;
	 *
	 *	load_aligned_val = *cap_aligned_load_ptr++;
	 *
	 * 	store_aligned_val.upper = (tmp >> {t2}) |
	 *				(load_aligned_val.upper << {t3});
	 *
	 *	*cap_aligned_store_ptr++ = store_aligned_val;
	 *
	 * } while (cap_aligned_store_ptr < {a5});
	 *
	 * Case 2:
	 * Fix Misalignment Copy Loop for shifting from upper capability
	 * load_aligned_val = *cap_aligned_load_ptr++;
	 * do {
	 *	tmp = load_aligned_val.upper;
	 *
	 *	load_aligned_val = *cap_aligned_load_ptr++;
	 *
	 * 	store_aligned_val.lower = (tmp >> {t2}) |
	 *				(load_aligned_val.lower << {t3});
	 *
	 * 	store_aligned_val.upper = (load_aligned_val.lower >> {t2}) |
	 *				(load_aligned_val.upper << {t3});
	 *
	 *	*cap_aligned_store_ptr++ = store_aligned_val;
	 *
	 * } while (cap_aligned_store_ptr < {a5});
	 */
.Lmisaligned_fixup_shift_cap_low:
	neg	t3, t2
1:
	srl	a3, t0, t2
	yhir	t0, t0
	sll	t1, t0, t3
	or	t1, t1, a3
	srl	a3, t0, t2
	fixup ly	t0, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, CSZREG
	sll	t5, t0, t3
	or	t5, t5, a3
	yhiw	t1, t1, t5
	fixup sy	t1, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, CSZREG
	yadd	a0, a0, CSZREG
	bltu	a0, a5, 1b

	bltu	a0, a4, .Ltail_byte_copy_forward
	j	.Lexit_copy_user

.Lmisaligned_fixup_shift_cap_hi:
	neg	t3, t2
	yhir	t0, t0
1:
	srl	a3, t0, t2
	fixup ly	t0, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, CSZREG
	sll	t1, t0, t3
	or	t1, t1, a3
	srl	a3, t0, t2
	yhir	t0, t0
	sll	t5, t0, t3
	or	t5, t5, a3
	yhiw	t1, t1, t5
	fixup sy	t1, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, CSZREG
	yadd	a0, a0, CSZREG
	bltu	a0, a5, 1b

	bltu	a0, a4, .Ltail_byte_copy_forward
	j	.Lexit_copy_user

	/*
	 * When accessing a memory address that is misaligned to the CLEN but
	 * aligned to the XLEN, XLEN-aligned load/store instructions can
	 * directly access the leading and trailing XLEN-sized chunks
	 * encompassing the misaligned data, thereby avoiding the use of lc and
	 * sc instructions for redundant data access.
	 */
.Lcap_misaligned_word_aligned_copy_forward:
	addi	a5, a4, -(SZREG+CSZREG-1)
	bgeu	a0, a5, .Ltail_byte_copy_forward

	ymv	a6, a1

	fixup REG_L	t0, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, SZREG
	fixup ly	t1, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, CSZREG
	yhiw	t0, t0, t1
	fixup sy	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, CSZREG
	yadd	a0, a0, CSZREG
	bgeu	a0, a5, 2f
1:
	yhir	t0, t1
	fixup ly	t1, 0(a6), .Ltail_byte_copy_forward
	yadd	a6, a6, CSZREG
	yhiw	t0, t0, t1
	fixup sy	t0, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, CSZREG
	yadd	a0, a0, CSZREG
	bltu	a0, a5, 1b
2:
	yhir	t1, t1
	fixup REG_S	t1, 0(a0), .Ltail_byte_copy_forward
	yadd	a1, a1, SZREG
	yadd	a0, a0, SZREG

	bltu	a0, a4, .Ltail_byte_copy_forward
	j	.Lexit_copy_user
SYM_FUNC_END(__cheri_usercopy_sum_enabled)
