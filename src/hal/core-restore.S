// core-restore.S  --  core state restore routine (used by PSO)

// Copyright (c) 2012-2023 Tensilica Inc.
//
// Permission is hereby granted, free of charge, to any person obtaining
// a copy of this software and associated documentation files (the
// "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish,
// distribute, sublicense, and/or sell copies of the Software, and to
// permit persons to whom the Software is furnished to do so, subject to
// the following conditions:
//
// The above copyright notice and this permission notice shall be included
// in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
// MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
// IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
// CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
// TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
// SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

#include <xtensa/coreasm.h>
#include <xtensa/corebits.h>
#include <xtensa/cacheasm.h>
#include <xtensa/cacheattrasm.h>
#include <xtensa/xdm-regs.h>
#include <xtensa/config/core-isa.h>
#include <xtensa/mpuasm.h>
#include <xtensa/hal-core-state.h>


#if (XCHAL_HAVE_XEA2 || XCHAL_HAVE_XEA3)

	.text

/*  For asm macros; works for positive a,b smaller than 1000:  */
# define GREATERTHAN(a,b)   (((b)-(a)) & ~0xFFF)



	//  void  xthal_core_restore(unsigned retvalue, XthalCoreState *savearea)
	//
	//  Restore processor state.
	//  If save area signature is bad, function just returns.
	//  Else, processor state is restored, and execution resumes
	//  according to that saved processor state.
	//
	//  On entry:
	//	Caches are ready to use (initialized or warm, as the case may be).
	//
	.align	4
	.global	xthal_core_restore
	.type   xthal_core_restore,@function
xthal_core_restore:
	abi_entry

	//  Check the save area's signature:
	movi	a5, CORE_STATE_SIGNATURE
	l32i	a4, a3, CS_SA_signature
	movi	a6, 0
	bne	a4, a5, 1f			// if bad, just return

#if XCHAL_HAVE_INTERRUPTS
# if XCHAL_HAVE_XEA2
	rsil	a4, 15				// disable interrupts...
#  if XCHAL_NUM_INTERRUPTS > 96
	wsr.intenable3	a6
#  endif
#  if XCHAL_NUM_INTERRUPTS > 64
	wsr.intenable2	a6
#  endif
#  if XCHAL_NUM_INTERRUPTS > 32
	wsr.intenable1	a6
#  endif
	wsr.intenable	a6
# elif XCHAL_HAVE_XEA3
	movi	a4, PS_DI
	xps	a4, a4				// disable interrupts
# endif
#endif

	//  Here, call0 is used as an unlimited range jump.  It does not return.
	call0	xthal_core_restore_nw

1:	abi_return

	.size	xthal_core_restore, . - xthal_core_restore



	//  Restore processor state.
	//  On entry:
	//	Caches are ready to use (initialized or warm, as the case may be).
	//	a2 = return value passed to restored processor state
	//	a3 = pointer to save area to restore from
	//	INTENABLE = 0  (interrupts all disabled)
	//	LITBASE = initialized (per reset vector, not restored)
	//	touching a4..a7 won't overflow
	//	other registers are mostly undefined
	//
	.align	4
	.global	xthal_core_restore_nw
	.type   xthal_core_restore_nw,@function
xthal_core_restore_nw:

#if XCHAL_HAVE_WINDOWED
#if XCHAL_HAVE_XEA2
	s32i	a2, a3, CS_SA_areg + 2*4	// save a2 thru rotation
	wsr.excsave1	a3			// save a3 thru rotation
	l32i	a6, a3, CS_SA_windowstart	// restore windowstart
	l32i	a5, a3, CS_SA_windowbase	// restore windowbase
	wsr.windowstart	a6
	wsr.windowbase	a5
	rsync
	//  a0-a15 have possibly all changed, so need to reload a3
	rsr.excsave1	a3			// restore a3
	l32i	a2, a3, CS_SA_areg + 2*4	// restore a2 (return value)
#endif
#if XCHAL_HAVE_XEA3
	s32i	a2, a3, CS_SA_areg + 2*4	// save a2
	wsr.epc	a3				// save a3
	l32i	a5, a3, CS_SA_wb
	wsr.wb	a5				// restore WB
	rsync
	rsr.epc	a3				// restore a3
	l32i	a2, a3, CS_SA_areg + 2*4	// restore a2
#endif
#endif

	//movi	a0, 0
	l32i	a0, a3, CS_SA_restore_label     // xthal_core_save_common's return PC

	//  Just for consistency...
#if (XCHAL_HAVE_INTERRUPTS || XCHAL_HAVE_EXCEPTIONS) && (XCHAL_HAVE_XEA2)
	movi	a4, 0x11
	wsr.ps	a4
	rsync
#endif

	l32i	a5, a3, CS_SA_sar		// restore sar
	wsr.sar	a5

#if XCHAL_HAVE_PSO_CDM
	//  Restore PWRCTL (except ShutProcOffOnPWait, cleared when all is done).
	movi	a4, XDM_MISC_PWRCTL
	movi	a7, PWRCTL_CORE_SHUTOFF		// aka ShutProcOffOnPWait
	rer	a6, a4				// read pwrctl
	l32i	a5, a3, CS_SA_pwrctl		// get saved pwrctl
	and	a7, a7, a6			// keep just ShutProcOffOnPWait bit
	or	a5, a5, a7			// keep it set if already set (clear later)
	wer	a5, a4				// restore pwrctl (except ShutProcOffOnPWait)
#endif

#if XCHAL_HAVE_XEA2
	.set	_idx, 2
	.rept	XCHAL_NUM_INTLEVELS+XCHAL_HAVE_NMI-1
	l32i	a5, a3, CS_SA_epc + 4*(_idx-2)
	INDEX_SR wsr.epc a5
	l32i	a5, a3, CS_SA_eps + 4*(_idx-2)
	INDEX_SR wsr.eps a5
	l32i	a5, a3, CS_SA_excsave + 4*(_idx-2)
	INDEX_SR wsr.excsave a5
	.set	_idx, _idx+1
	.endr
#endif

	//  Do not restore loop registers, as they are not saved.
	//  Simply zero them, as a hard reset may not be guaranteed.
#if XCHAL_HAVE_LOOPS
	movi	a5, 0
	wsr.lbeg	a5
	wsr.lend	a5
	wsr.lcount	a5
#endif
#if XCHAL_HAVE_ABSOLUTE_LITERALS
	l32i	a5, a3, CS_SA_litbase
	wsr.litbase	a5
#endif
#if XCHAL_HAVE_VECBASE
	l32i	a5, a3, CS_SA_vecbase
	wsr.vecbase	a5
#endif
#if XCHAL_HAVE_ATOMCTL
	l32i	a5, a3, CS_SA_atomctl
	wsr.atomctl	a5
#endif
#if XCHAL_HAVE_PREFETCH
	l32i	a5, a3, CS_SA_prefctl
	wsr.prefctl	a5
#endif
#if XCHAL_USE_MEMCTL
	l32i	a5, a3, CS_SA_memctl
	wsr.memctl	a5
#endif
#if XCHAL_HAVE_ISB
	l32i	a5, a3, CS_SA_isb
	wsr.isb		a5
#endif
#if XCHAL_HAVE_ITB
	l32i	a5, a3, CS_SA_itb
	wsr.itb		a5
#endif

#if XCHAL_HAVE_IRAMCFG
	.macro	rest_iramcfg    num
	l32i	a5, a3, CS_SA_iramcfg + 4*\num
	wsr	a5, IRAM0CFG + 2*\num
	.endm
	xt_iterate	0, XCHAL_NUM_INSTRAM-1, rest_iramcfg
#endif
#if XCHAL_HAVE_DRAMCFG
	.macro	rest_dramcfg    num
	l32i	a5, a3, CS_SA_dramcfg + 4*\num
	wsr	a5, DRAM0CFG + 2*\num
	.endm
	xt_iterate	0, XCHAL_NUM_DATARAM-1, rest_dramcfg
#endif

#if XCHAL_HAVE_DEBUG && XCHAL_HAVE_XEA2
	//  NOTE:  restore of debug state is conditional,
	//  as the power-down and wakeup code might be actively debugged.
	rsr.icountlevel	a5
	bnez	a5, 1f				// skip if being single-stepped (not failsafe!)
	l32i	a5, a3, CS_SA_icount
	wsr.icount	a5
	l32i	a5, a3, CS_SA_icountlevel
	wsr.icountlevel	a5
1:
	//l32i	a5, a3, CS_SA_debugcause	// (won't get restored?)
	//wsr.debugcause	a5
	//l32i	a5, a3, CS_SA_ddr	
	//wsr.ddr	a5
# if XCHAL_NUM_IBREAK
	rsr.ibreakenable	a6
	bnez	a5, 1f				// skip restore if already some ibreaks defined

	.set	_idx, 0
	.rept	XCHAL_NUM_IBREAK
	l32i	a5, a3, CS_SA_ibreaka + 4*_idx
	INDEX_SR wsr.ibreaka a5
	.set	_idx, _idx+1
	.endr

	l32i	a5, a3, CS_SA_ibreakenable
	wsr.ibreakenable	a5
1:
# endif
	.set	_idx, 0
	.rept	XCHAL_NUM_DBREAK
	INDEX_SR rsr.dbreakc a6
	bbsi.l	a6, 30, 1f			// skip restore of that dbreak if already active
	bbsi.l	a6, 31, 1f			// ditto
	l32i	a5, a3, CS_SA_dbreaka + 4*_idx
	INDEX_SR wsr.dbreaka a5
	l32i	a5, a3, CS_SA_dbreakc + 4*_idx
	INDEX_SR wsr.dbreakc a5
1:
	.set	_idx, _idx+1
	.endr
#endif

	.set	_idx, 0
	.rept	XCHAL_NUM_MISC_REGS
	l32i	a5, a3, CS_SA_misc + 4*_idx
	INDEX_SR wsr.misc a5
	.set	_idx, _idx+1
	.endr

#if XCHAL_HAVE_MEM_ECC_PARITY
# if XCHAL_HAVE_XEA2
	/*  MEPC, MEPS, and MESAVE are not saved as the core will not be
	 *  powered off during exception handling.  Zero them upon restore.
	 */
	movi	a5, 0
	wsr.mepc	a5
	wsr.meps	a5
	wsr.mesave	a5
# endif
	l32i	a5, a3, CS_SA_mesr
	wsr.mesr	a5
	l32i	a5, a3, CS_SA_mecr
	wsr.mecr	a5
	l32i	a5, a3, CS_SA_mevaddr
	wsr.mevaddr	a5
#endif

	/*  Restore callee-saved and thread-global TIE state.
	 *  Caller-saved state will have been stored prior to function call.
	 */
#if XCHAL_NCP_SA_SIZE > 0
	// restore non-coprocessor state
	addi	a4, a3, CS_SA_ncp
	xchal_ncp_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_HAVE_CP
	movi	a6, -1
	wsr.cpenable	a6			// enable all coprocessors
	rsync
#if XCHAL_CP0_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp0
	xchal_cp0_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP1_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp1
	xchal_cp1_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP2_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp2
	xchal_cp2_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP3_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp3
	xchal_cp3_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP4_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp4
	xchal_cp4_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP5_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp5
	xchal_cp5_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP6_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp6
	xchal_cp6_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
#if XCHAL_CP7_SA_SIZE > 0
	addi	a4, a3, CS_SA_cp7
	xchal_cp7_load	a4, a5,a6,a7,a8 select=XTHAL_SAS_TIE|XTHAL_SAS_NOCC|XTHAL_SAS_CALE|XTHAL_SAS_GLOB
#endif
	l32i	a5, a3, CS_SA_cpenable
	wsr.cpenable	a5
#endif

	/*  TLB state */
	//  This restore code does not work in the general case,
	//  for CaXLT or full MMU, in particular when any address mappings
	//  were active when saved, that don't match reset state and affect
	//  code and data currently being accessed for restore.
#if XCHAL_HAVE_MIMIC_CACHEATTR || XCHAL_HAVE_XLT_CACHEATTR
	addi	a4, a3, CS_SA_tlbs	// where to start loading TLB entry info
	movi	a5, 0x20000000
	movi	a6, 0
1:
	l32i	a7, a4, 0
	wdtlb	a7, a6			// write DTLB entry PPN + CA
	dsync
	l32i	a7, a4, 4
	j	2f
	//  Ensure WITLB and ISYNC are in same cache line, when writing ITLB 
	//  entry that maps this currently running code
	//  (micro-architecture defined sequence):
	.begin	no-transform
	.align	16
2:	witlb	a7, a6			// write ITLB entry PPN + CA
	isync
	.end	no-transform
	nop
	nop
	addi	a4, a4, 8
	add	a6, a6, a5
	bnez	a6, 1b

#elif XCHAL_HAVE_PTP_MMU
	addi	a4, a3, CS_SA_tlbs	// where to start storing TLB entry info
	movi	a10, _xthal_pso_tlbmap
	movi	a11, _xthal_pso_tlbmap_end
	l32i	a14, a3, CS_SA_dtlbcfg
	l32i	a15, a3, CS_SA_itlbcfg
	wsr.dtlbcfg	a14		// page size index (0..3) for each DTLB way
	wsr.itlbcfg	a15		// page size index (0..3) for each ITLB way
	l32i	a5, a3, CS_SA_ptevaddr
	wsr.ptevaddr	a5
	rsync
	//  Loop from last way to first (less register pressure that way).
.Loop_tlbmap_rest:
	addi	a11, a11, -8		// next way
	l32i	a8, a11, 0		// map of four (page size log2) per index for this way
	// DTLB page size:
	extui	a12, a14, 0, 4		// page size index for this DTLB way
	srli	a14, a14, 4		// (for next way)
	ssa8l	a12			// prepare to shift right by 8*a12
	srl	a12, a8			// page size log2 for this DTLB way
	ssl	a12			// prepare to shift left by a12
	movi	a12, 1			// (to compute 1 << (page size log2))
	sll	a12, a12		// page size for this DTLB way

	//  Restore all entries of this DTLB way:
	l32i	a9, a11, 4		// number of entries for this way
	sub	a5, a11, a10		// way number * 8
	srli	a5, a5, 3		// way number
	extui	a9, a9, 0, 8
1:
	l32i	a6, a4, 0		// read entry VPN + ASID
	extui	a7, a6, 0, 8		// get ASID
	bnez	a7, 2f			// if non-zero, need WDTLB
	add	a6, a6, a5		// zero, so need IDTLB - add way number
	idtlb	a6			// invalidate DTLB entry
	j	5f
2:	//  Non-zero ASID.  Put in RASID and adjust PS.RING accordingly.
	bgeui	a7, 5, 3f		// branch if ASID >= 5
	addi	a7, a7, -1
	slli	a7, a7, 6		// PS.RING = ASID - 1
	addi	a7, a7, 0x11		// PS.EXCM=1, PS.INTLEVEL=1
	movi	a6, 0x04030201		// for ASID in {1 .. 4}
	j	4f
3:	// ASID >= 5, place it in RASID
	movi	a6, 0x00030201
	slli	a7, a7, 24
	add	a6, a7, a6		// RASID = 0x <ASID> 03 02 01
	movi	a7, 0xd1		// PS.RING=3, PS.EXCM=1, PS.INTLEVEL=1
4:	wsr.rasid	a6
	wsr.ps	a7
	rsync
	l32i	a6, a4, 0		// read entry VPN + ASID
	l32i	a7, a4, 4		// read entry PPN + CA
	srli	a6, a6, 8		// replace ASID ...
	slli	a6, a6, 8		// ...
	add	a6, a6, a5		// ... with way number
	wdtlb	a7, a6			// write DTLB entry ...
5:	dsync
	addi	a4, a4, 8
	add	a5, a5, a12		// next entry of this DTLB way
	addi	a9, a9, -1
	bnez	a9, 1b

	// ITLB page size:
	extui	a12, a15, 0, 4		// page size index for this ITLB way
	srli	a15, a15, 4		// (for next way)
	ssa8l	a12			// prepare to shift right by 8*a12
	srl	a12, a8			// page size log2 for this ITLB way
	ssl	a12			// prepare to shift left by a12
	movi	a12, 1			// (to compute 1 << (page size log2))
	sll	a12, a12		// page size for this ITLB way

	//  Restore all entries of this ITLB way:
	l32i	a9, a11, 4		// number of entries for this way
	sub	a5, a11, a10		// way number * 8
	srli	a5, a5, 3		// way number
	bbsi.l	a9, 15, 6f		// skip ITLB if is a DTLB-only way
	extui	a9, a9, 0, 8
1:
	l32i	a6, a4, 0		// read entry VPN + ASID
	extui	a7, a6, 0, 8		// get ASID
	bnez	a7, 2f			// if non-zero, need WITLB
	add	a6, a6, a5		// zero, so need IITLB - add way number
	iitlb	a6			// invalidate ITLB entry
	j	5f
2:	//  Non-zero ASID.  Put in RASID and adjust PS.RING accordingly.
	bgeui	a7, 5, 3f		// branch if ASID >= 5
	addi	a7, a7, -1
	slli	a7, a7, 6		// PS.RING = ASID - 1
	addi	a7, a7, 0x11		// PS.EXCM=1, PS.INTLEVEL=1
	movi	a6, 0x04030201		// for ASID in {1 .. 4}
	j	4f
3:	// ASID >= 5, place it in RASID
	movi	a6, 0x00030201
	slli	a7, a7, 24
	add	a6, a7, a6		// RASID = 0x <ASID> 03 02 01
	movi	a7, 0xd1		// PS.RING=3, PS.EXCM=1, PS.INTLEVEL=1
4:	wsr.rasid	a6
	wsr.ps	a7
	rsync
	l32i	a6, a4, 0		// read entry VPN + ASID
	l32i	a7, a4, 4		// read entry PPN + CA
	srli	a6, a6, 8		// replace ASID ...
	slli	a6, a6, 8		// ...
	add	a6, a6, a5		// ... with way number
	j	8f
	.align	16			// ensure WITLB and ISYNC in same cache line
8:	witlb	a7, a6			// write ITLB entry ...
5:	isync
	addi	a4, a4, 8
	add	a5, a5, a12		// next entry of this ITLB way
	addi	a9, a9, -1
	bnez	a9, 1b
6:

	bne	a11, a10, .Loop_tlbmap_rest	// loop for next TLB way
	l32i	a5, a3, CS_SA_rasid
	wsr.rasid	a5
	movi	a6, 0x11
	wsr.ps	a6
	rsync
	//  Done saving TLBs.
#endif

#if XCHAL_HAVE_MPU
	addi	a4, a3, CS_SA_mpuvalid		// can be > immediate range
	l32i	a4, a4, 0
	beqz	a4, .Lskipmpu
	addi	a4, a3, CS_SA_mpuentry		// MPU restore location
	movi	a5, XCHAL_MPU_ENTRIES
	mpu_write_map  a4, a5, a6, a7, a8, a9, a10, a11, a12, a13
# if XCHAL_HAVE_CACHEADRDIS
	l32i	a4, a3, CS_SA_cacheadrdis
	wsr.cacheadrdis a4
	dsync
# endif
.Lskipmpu:
#endif

#if XCHAL_HAVE_WINDOWED
	// All the stack frames (except for our own) are supposed to be spilled
	// into the stack. So now we restore the saved registers for our caller
	// (and its caller) into the correct locations in the stack. See the
	// comments in core-save.S and also the Xtensa Programmers Guide for
	// more information. Of course we only restore if there is valid saved
	// state.

	l32i	a4, a3, CS_SA_caller_regs_saved		// flag
	beqz	a4, .Lendcr				// skip restore if 0

#if XCHAL_HAVE_XEA2
	// Restore our caller's a0-a3

	l32i	a1, a3, CS_SA_areg + 1*4		// restore a1
	addi	a4, a1, -16
	l32i	a5, a3, CS_SA_caller_regs
	l32i	a6, a3, CS_SA_caller_regs + 4
	s32i	a5, a4, 0				// caller a0
	s32i	a6, a4, 4				// caller a1
	l32i	a5, a3, CS_SA_caller_regs + 8
	l32i	a6, a3, CS_SA_caller_regs + 12
	s32i	a5, a4, 8				// caller a2
	s32i	a6, a4, 12				// caller a3

	// Now restore our callers caller's a0-a3

	l32i	a5, a3, CS_SA_caller_regs + 16
	l32i	a6, a3, CS_SA_caller_regs + 20
	s32i	a5, a1, 0				// caller caller a0
	s32i	a6, a1, 4				// caller caller a1
	l32i	a5, a3, CS_SA_caller_regs + 24
	l32i	a6, a3, CS_SA_caller_regs + 28
	s32i	a5, a1, 8				// caller caller a2
	s32i	a6, a1, 12				// caller caller a3

	// Now restore caller's a4-a11 as required
	// NOTE a0 is pointing to xthal_core_save() not the actual caller

	l32i	a4, a3, CS_SA_areg			// load actual return address
	extui	a4, a4, 30, 2				// top 2 bits of ret addr
	blti	a4, 2, .Lendcr
	l32i	a5, a1, 4				// a5 <- caller caller a1
	slli	a4, a4, 4
	sub	a4, a5, a4				// a4 <- bottom of extra save area
	addi	a5, a5, -16				// a5 <- top of extra save area
	addi	a6, a3, CS_SA_caller_regs + 32		// location to start restore from
.Lcrloop:
	l32i	a7, a6, 0				// Restore in groups of 4 registers
	l32i	a8, a6, 4
	s32i	a7, a4, 0
	s32i	a8, a4, 4
	l32i	a7, a6, 8
	l32i	a8, a6, 12
	s32i	a7, a4, 8
	s32i	a8, a4, 12
	addi	a4, a4, 16
	addi	a6, a6, 16
	blt	a4, a5, .Lcrloop
#endif
#if XCHAL_HAVE_XEA3
	mov	a1, a4				// a1 saved as CS_SA_caller_regs_saved flag if non-zero

	// Restore our caller's a0-a7 to the spill area (a1-32)
	// followed by caller's caller's a0-a7 to (a1+0).

	addi    a4, a1, -32			// start of spill area
	addi    a8, a1, 32			// end of spill area
	addi    a7, a3, CS_SA_caller_regs	// start of save area
.L1:
	l32i	a5, a7, 0
	l32i	a6, a7, 4
	s32i	a5, a4, 0
	s32i	a6, a4, 4
	addi	a4, a4, 8			// advance write ptr
	bge	a4, a8, .L2			// if all done then break
	addi	a7, a7, 8			// advance read ptr
	j	.L1				// repeat
.L2:
#endif
.Lendcr:
#endif

	// Restore timers and CCOUNT right before enabling interrupts. We will
	// try to restore any timer interrupts that were pending (as indicated
	// by the INTERRUPT register) at the time of the state save.
#if XCHAL_HAVE_CCOUNT
	.macro	restore_timer	num intr
	l32i	a5, a3, CS_SA_ccompare + 4*\num		// Load CCOMPARE value
 #if XCHAL_HAVE_XEA2
	.if GREATERTHAN(\intr,95)
	  l32i	a6, a3, CS_SA_interrupt3		// Load old INTERRUPT value
	.elseif GREATERTHAN(\intr,63)
	  l32i	a6, a3, CS_SA_interrupt2		// Load old INTERRUPT value
	.elseif GREATERTHAN(\intr,31)
	  l32i	a6, a3, CS_SA_interrupt1		// Load old INTERRUPT value
	.else
	  l32i	a6, a3, CS_SA_interrupt			// Load old INTERRUPT value
	.endif
 #endif
	writesr	ccompare \num a5			// Restore CCOMPARE
	bbci.l	a6, \intr & 31, .Lrtdone\num			// Intr not set for this timer
	addi	a5, a5, -1				// CCOUNT = CCOMPARE - 1
.Lrttry\num:
	wsr.ccount	a5				// Set CCOUNT and wait
	esync
	nop
 #if XCHAL_HAVE_XEA2
	.if GREATERTHAN(\intr,95)
	  rsr.interrupt3	a6
	.elseif GREATERTHAN(\intr,63)
	  rsr.interrupt2	a6
	.elseif GREATERTHAN(\intr,31)
	  rsr.interrupt1	a6
	.else
	  rsr.interrupt	a6
	.endif
	bbci.l	a6, \intr & 31, .Lrttry\num			// If intr not set then retry
 #endif
.Lrtdone\num:
	.endm

#if XCHAL_NUM_TIMERS > 0
	restore_timer	0 XCHAL_TIMER0_INTERRUPT
#endif
#if XCHAL_NUM_TIMERS > 1
	restore_timer	1 XCHAL_TIMER1_INTERRUPT
#endif
#if XCHAL_NUM_TIMERS > 2
	restore_timer	2 XCHAL_TIMER2_INTERRUPT
#endif
#if XCHAL_NUM_TIMERS > 3
	restore_timer	3 XCHAL_TIMER3_INTERRUPT
#endif

	.macro	branch_if_intr_set	intr label load0
#if XCHAL_HAVE_XEA2
	.if GREATERTHAN(\intr,95)
	  l32i	a5, a3, CS_SA_interrupt3		// Load old intr value
	.elseif GREATERTHAN(\intr,63)
	  l32i	a5, a3, CS_SA_interrupt2		// Load old intr value
	.elseif GREATERTHAN(\intr,31)
	  l32i	a5, a3, CS_SA_interrupt1		// Load old intr value
	.else
	  .ifgt \load0					// Reload not always necessary
	    l32i	a5, a3, CS_SA_interrupt		// Load old intr value
	  .endif
	.endif
	  bbsi.l	a5, \intr & 31, \label		// Skip if intr set
#endif
	.endm

	// Attempt to clear any spurious timer interrupts caused by the CCOUNT
	// dance above.
#if XCHAL_NUM_TIMERS > 0
	l32i	a5, a3, CS_SA_ccount			// Restore CCOUNT
	wsr.ccount	a5
	branch_if_intr_set	XCHAL_TIMER0_INTERRUPT, .Lx1, 1
	rsr.ccompare0	a6				// Force timer0 intr clear
	wsr.ccompare0	a6
.Lx1:
#if XCHAL_NUM_TIMERS > 1
	branch_if_intr_set	XCHAL_TIMER1_INTERRUPT, .Lx2, (XCHAL_NUM_INTERRUPTS > 32)
	rsr.ccompare1	a6				// Force timer1 intr clear
	wsr.ccompare1	a6
.Lx2:
#endif
#if XCHAL_NUM_TIMERS > 2
	branch_if_intr_set	XCHAL_TIMER2_INTERRUPT, .Lx3, (XCHAL_NUM_INTERRUPTS > 32)
	rsr.ccompare2	a6				// Force timer2 intr clear
	wsr.ccompare2	a6
.Lx3:
#endif
#if XCHAL_NUM_TIMERS > 3
	branch_if_intr_set	XCHAL_TIMER3_INTERRUPT, .Lx4, (XCHAL_NUM_INTERRUPTS > 32)
	rsr.ccompare3	a6				// Force timer3 intr clear
	wsr.ccompare3	a6
.Lx4:
#endif
#endif

	l32i	a5, a3, CS_SA_ccount			// Restore CCOUNT again
	wsr.ccount	a5
#endif

#if XCHAL_HAVE_INTERRUPTS && XCHAL_HAVE_XEA2
	rsil	a6, 15				// disable interrupts before enabling with INTENABLE

	.macro	restore_swint	blk swmask
	l32i	a5, a3, CS_SA_intenable\blk
	wsr.intenable\blk	a5
	movi	a4, \swmask	// restore any pending software interrupts
	l32i	a5, a3, CS_SA_interrupt\blk
	and	a5, a5, a4
	wsr.intset\blk	a5
	.endm

# if XCHAL_NUM_INTERRUPTS > 96
	restore_swint	3 XCHAL_INTTYPE_MASK3_SOFTWARE
# endif
# if XCHAL_NUM_INTERRUPTS > 64
	restore_swint	2 XCHAL_INTTYPE_MASK2_SOFTWARE
# endif
# if XCHAL_NUM_INTERRUPTS > 32
	restore_swint	1 XCHAL_INTTYPE_MASK1_SOFTWARE
# endif
	l32i	a5, a3, CS_SA_intenable
	wsr.intenable	a5
	movi	a4, XCHAL_INTTYPE_MASK_SOFTWARE	// restore any pending software interrupts
	l32i	a5, a3, CS_SA_interrupt
	and	a5, a5, a4
	wsr.intset	a5
	rsync
#endif

#if XCHAL_HAVE_INTERRUPTS && XCHAL_HAVE_XEA3
	// Restore the state of the interrupt controller.
	// 1) PS.DI should be set at this point, so no interrupts should be taken
	//    except for NMI.
	// 2) Don't restore the Global Ctrl register until all interrupts have
	//    been restored. Don't want to set the NMILock bit too early.
	// 3) Restore only enable/pending/priority/sensitivity for each interrupt.

	movi	a6, IC_CTRLBASE - 4		// Intr ctrl reg 0 address - 4
	addi	a7, a3, CS_SA_ic_ctrl		// Saved array start address
	movi	a8, XCHAL_NUM_INTERRUPTS
	movi	a4, (INTCTRL_ENABLE_WRITE | INTCTRL_SENS_WRITE | INTCTRL_PRIO_WRITE | INTCTRL_PEND_WRITE)
.L3:
	l32i	a5, a7, 0			// saved value
	addi	a6, a6, 4			// reg address
	or	a5, a5, a4			// set write-enable bits
	wer	a5, a6				// restore interrupt state
	addi	a7, a7, 4
	addi	a8, a8, -1
	bnez	a8, .L3

	l32i	a5, a3, CS_SA_ic_curpri
	movi	a6, ICREG_CURPRI
	wer	a5, a6				// restore current priority register
	l32i	a5, a3, CS_SA_ic_globctrl
	movi	a6, ICREG_GLOBCTRL
	wer	a5, a6				// restore global ctrl register
#endif

#if (XCHAL_HAVE_INTERRUPTS || XCHAL_HAVE_EXCEPTIONS)
# if XCHAL_HAVE_XEA2
	l32i	a5, a3, CS_SA_epc1
	wsr.epc1	a5
	l32i	a5, a3, CS_SA_excsave1
	wsr.excsave1	a5
# endif
# if XCHAL_HAVE_XEA3
	l32i	a5, a3, CS_SA_epc
	wsr.epc		a5
	l32i	a5, a3, CS_SA_exccause
	wsr.exccause	a5
#  if XCHAL_HAVE_IMPRECISE_EXCEPTIONS
	l32i	a5, a3, CS_SA_ieextern
	wsr.ieextern	a5
#  endif
# endif
# ifdef XCHAL_DOUBLEEXC_VECTOR_VADDR
	l32i	a5, a3, CS_SA_depc
	wsr.depc	a5
# endif
	//wsr.ps	a4			// PS restored by caller
	//rsync
#endif

#if XCHAL_HAVE_PSO_CDM
	//  As late as possible, wait for debug to wakeup, and clear PWRCTL.ShutProcOffOnPWait.
	movi	a4, XDM_MISC_PWRCTL
	rer	a5, a4				// read pwrctl

	//  Wait for debug powerup to complete (if started):
	bbci.l	a5, PWRCTL_DEBUG_WAKEUP_SHIFT, 1f
	movi	a7, XDM_MISC_PWRSTAT
2:	rer	a6, a7				// read PWRSTAT
	bbci.l	a6, PWRSTAT_DEBUG_DOMAIN_ON_SHIFT, 2b	// loop until debug is powered up
1:

	movi	a7, ~PWRCTL_CORE_SHUTOFF	// aka ShutProcOffOnPWait
	and	a5, a5, a7			// clear ShutProcOffOnPWait bit
	wer	a5, a4				// update pwrctl
#endif

	movi	a4, 0
	s32i	a4, a3, CS_SA_signature		// make sure save area is marked as no longer valid
#if XCHAL_DCACHE_IS_WRITEBACK
	dhwb	a3, CS_SA_signature
#endif
	ret					// return from xthal_core_save_common
						// NOTE: a2 holds return value as specified to
						// xthal_core_restore()

	.size	xthal_core_restore_nw, . - xthal_core_restore_nw

#endif // (XCHAL_HAVE_XEA2 || XCHAL_HAVE_XEA3)
