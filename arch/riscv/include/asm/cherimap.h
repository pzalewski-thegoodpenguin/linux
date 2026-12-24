#ifndef __ASM_CHERIMAP_H
#define __ASM_CHERIMAP_H

/* Instructions */
#define __CAPINSN_addi	yaddi
#define __CAPINSN_yaddi	yaddi
#define __INTINSN_addi	addi
#define __INTINSN_yaddi	addi
#define __CAPINSN_add	yadd
#define __CAPINSN_yadd	yadd
#define __INTINSN_add	add
#define __INTINSN_yadd	add
#define __CAPINSN_mv	ymv
#define __CAPINSN_ymv	ymv
#define __INTINSN_mv	mv
#define __INTINSN_ymv	mv
#define __CAPINSN_la	lgy
#define __CAPINSN_lgy	lgy
#define __INTINSN_la	la
#define __INTINSN_lgy	la

#ifdef CONFIG_CHERI_KERNEL
#define __CINSN(I)	__CAPINSN_##I
#define __IINSN(I)	__INTINSN_##I
#else /* CONFIG_CHERI_KERNEL */
#define __CINSN(I)	I
#define __IINSN(I)	I
#endif /* CONFIG_CHERI_KERNEL */

#ifdef __ASSEMBLY__
#define CINSN(I)	__CINSN(I)
#define IINSN(I)	__IINSN(I)
#else /* __ASSEMBLY__ */
#define ___TOSTR(X)	#X
#define __TOSTR(X)	___TOSTR(X)
#define CINSN(I)	__TOSTR(__CINSN(I))
#define IINSN(I)	__TOSTR(__IINSN(I))
#endif /* __ASSEMBLY__ */

#endif /* __ASM_CHERIMAP_H */
