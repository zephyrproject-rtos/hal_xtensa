/*
 * Copyright The Zephyr Project Contributors
 * SPDX-License-Identifier: MIT
 */

/* Call0 ABI (_nw) variants of the cache routines core-save.S calls */

#include <xtensa/coreasm.h>
#include <xtensa/cacheasm.h>

	.text

// void xthal_dcache_all_writeback_nw(void);

	.align	4
	.global	xthal_dcache_all_writeback_nw
	.type	xthal_dcache_all_writeback_nw, @function
xthal_dcache_all_writeback_nw:
	dcache_writeback_all	a2, a3, a4
	ret
	.size	xthal_dcache_all_writeback_nw, . - xthal_dcache_all_writeback_nw

// void xthal_dcache_all_writeback_inv_nw(void);

	.align	4
	.global	xthal_dcache_all_writeback_inv_nw
	.type	xthal_dcache_all_writeback_inv_nw, @function
xthal_dcache_all_writeback_inv_nw:
	dcache_writeback_inv_all	a2, a3, a4
	ret
	.size	xthal_dcache_all_writeback_inv_nw, . - xthal_dcache_all_writeback_inv_nw

// void xthal_dcache_region_writeback_nw(void *addr, unsigned size);

	.align	4
	.global	xthal_dcache_region_writeback_nw
	.type	xthal_dcache_region_writeback_nw, @function
xthal_dcache_region_writeback_nw:
	dcache_writeback_region	a2, a3, a4, a5
	ret
	.size	xthal_dcache_region_writeback_nw, . - xthal_dcache_region_writeback_nw
