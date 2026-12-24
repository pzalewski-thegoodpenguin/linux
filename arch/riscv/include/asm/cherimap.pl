use strict;
use warnings;

my @insns = (
	[ qw (addi yaddi) ],
	[ qw (add  yadd) ],
	[ qw (mv   ymv) ],
	[ qw (la   lgy) ],
);

print <<'EOF';
#ifndef __ASM_CHERIMAP_H
#define __ASM_CHERIMAP_H

/* Special registers */
#define __CAPREG_x0	x0
#define __CAPREG_c0	x0
#define __CAPREG_null	x0
#define __CAPREG_cnull	x0
#define __INTREG_x0	x0
#define __INTREG_c0	x0
#define __INTREG_null	x0
#define __INTREG_cnull	x0


/* Instructions */
EOF

foreach (@insns) {
	my ($i, $c) = @{$_};

	print "#define __CAPINSN_${i}\t${c}\n";
	print "#define __CAPINSN_${c}\t${c}\n";

	print "#define __INTINSN_${i}\t${i}\n";
	print "#define __INTINSN_${c}\t${i}\n";
}

print <<'EOF';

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
EOF
