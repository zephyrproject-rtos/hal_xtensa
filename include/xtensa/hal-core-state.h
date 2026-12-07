
/* hal-core-state.h  -  core state save area (used eg. by PSO) */

/*
 * Copyright (c) 2012-2023 Cadence Design Systems, Inc.
 *
 * Permission is hereby granted, free of charge, to any person obtaining
 * a copy of this software and associated documentation files (the
 * "Software"), to deal in the Software without restriction, including
 * without limitation the rights to use, copy, modify, merge, publish,
 * distribute, sublicense, and/or sell copies of the Software, and to
 * permit persons to whom the Software is furnished to do so, subject to
 * the following conditions:
 *
 * The above copyright notice and this permission notice shall be included
 * in all copies or substantial portions of the Software.
 *
 * THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND,
 * EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF
 * MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT.
 * IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY
 * CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT,
 * TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE
 * SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
 */

#ifndef XTHAL_CORE_STATE_H
#define XTHAL_CORE_STATE_H

#include <xtensa/xtensa-types.h>

/*  Import STRUCT_xxx macros for defining structures:  */
#include <xtensa/xtruntime-frames.h>
#include <xtensa/config/core.h>
#include <xtensa/config/tie.h>


#define CORE_STATE_SIGNATURE        UINT32_C(0xB1C5AFED)        /* pattern that indicates state was saved */


/*  xthal_core_shutoff() flags parameter values:  */
#define XTHAL_KEEPON_MEM            UINT32_C(0x00000100)        /* ==PWRCTL_MEM_WAKEUP */
#define XTHAL_KEEPON_MEM_SHIFT      8
#define XTHAL_KEEPON_DEBUG          UINT32_C(0x00001000)        /* ==PWRCTL_DEBUG_WAKEUP */
#define XTHAL_KEEPON_DEBUG_SHIFT    12

#define XTHAL_IDMA_NO_WAIT          UINT32_C(0x00010000)        /* Do not wait for idma to finish. Disable if necessary */
#define XTHAL_IDMA_WAIT_STANDBY     UINT32_C(0x00020000)        /* Also treat standby state as the end of wait */

#define XTHAL_COREF_PSO             UINT32_C(0x00000001)        /* do power shutoff */
#define XTHAL_COREF_PSO_SHIFT       0


/*
 *  Save area for saving entire core state, such as across Power Shut-Off (PSO).
 */

#if XCHAL_HAVE_XEA2 || XCHAL_HAVE_XEA3

STRUCT_BEGIN
STRUCT_FIELD (uint32_t,4,CS_SA_,signature)		// for checking whether state was saved
STRUCT_FIELD (uint32_t,4,CS_SA_,restore_label)
STRUCT_FIELD (uint32_t,4,CS_SA_,aftersave_label)
STRUCT_AFIELD(uint32_t,4,CS_SA_,areg,XCHAL_NUM_AREGS)
#if XCHAL_HAVE_WINDOWED
STRUCT_AFIELD(uint32_t,4,CS_SA_,caller_regs,16)	// save a max of 16 caller regs
STRUCT_FIELD (uint32_t,4,CS_SA_,caller_regs_saved)  // flag to show if caller regs saved
#endif
#if XCHAL_HAVE_PSO_CDM
STRUCT_FIELD (uint32_t,4,CS_SA_,pwrctl)
#endif
#if XCHAL_HAVE_WINDOWED
# if XCHAL_HAVE_XEA2
STRUCT_FIELD (uint32_t,4,CS_SA_,windowbase)
STRUCT_FIELD (uint32_t,4,CS_SA_,windowstart)
# else
STRUCT_FIELD (uint32_t,4,CS_SA_,wb)
# endif
#endif
STRUCT_FIELD (uint32_t,4,CS_SA_,ps)
STRUCT_FIELD (uint32_t,4,CS_SA_,sar)
#if XCHAL_HAVE_EXCEPTIONS
# if XCHAL_HAVE_XEA2
STRUCT_FIELD (uint32_t,4,CS_SA_,epc1)
STRUCT_FIELD (uint32_t,4,CS_SA_,excsave1)
#  ifdef XCHAL_DOUBLEEXC_VECTOR_VADDR
STRUCT_FIELD (uint32_t,4,CS_SA_,depc)
#  endif
# endif
# if XCHAL_HAVE_XEA3
STRUCT_FIELD (uint32_t,4,CS_SA_,epc)
STRUCT_FIELD (uint32_t,4,CS_SA_,exccause)
#  if XCHAL_HAVE_IMPRECISE_EXCEPTIONS
STRUCT_FIELD (uint32_t,4,CS_SA_,ieextern)
#  endif
# endif
#endif
#if XCHAL_HAVE_CP
STRUCT_FIELD (uint32_t,4,CS_SA_,cpenable)
#endif
#if XCHAL_HAVE_XEA2
# if XCHAL_NUM_INTLEVELS + XCHAL_HAVE_NMI >= 2
STRUCT_AFIELD(uint32_t,4,CS_SA_,epc,    XCHAL_NUM_INTLEVELS + XCHAL_HAVE_NMI - 1)
STRUCT_AFIELD(uint32_t,4,CS_SA_,eps,    XCHAL_NUM_INTLEVELS + XCHAL_HAVE_NMI - 1)
STRUCT_AFIELD(uint32_t,4,CS_SA_,excsave,XCHAL_NUM_INTLEVELS + XCHAL_HAVE_NMI - 1)
# endif
#endif
#if XCHAL_HAVE_ABSOLUTE_LITERALS
STRUCT_FIELD (uint32_t,4,CS_SA_,litbase)
#endif
#if XCHAL_HAVE_VECBASE
STRUCT_FIELD (uint32_t,4,CS_SA_,vecbase)
#endif
#if XCHAL_HAVE_ATOMCTL
STRUCT_FIELD (uint32_t,4,CS_SA_,atomctl)
#endif
#if XCHAL_HAVE_PREFETCH
STRUCT_FIELD (uint32_t,4,CS_SA_,prefctl)
#endif
#if XCHAL_USE_MEMCTL
STRUCT_FIELD (uint32_t,4,CS_SA_,memctl)
#endif
#if XCHAL_HAVE_CCOUNT
STRUCT_FIELD (uint32_t,4,CS_SA_,ccount)
STRUCT_AFIELD(uint32_t,4,CS_SA_,ccompare, XCHAL_NUM_TIMERS)
#endif
#if XCHAL_HAVE_XEA2 && XCHAL_HAVE_INTERRUPTS
STRUCT_FIELD (uint32_t,4,CS_SA_,intenable)
STRUCT_FIELD (uint32_t,4,CS_SA_,interrupt)
# if XCHAL_NUM_INTERRUPTS > 32
STRUCT_FIELD (uint32_t,4,CS_SA_,intenable1)
STRUCT_FIELD (uint32_t,4,CS_SA_,interrupt1)
# endif
# if XCHAL_NUM_INTERRUPTS > 64
STRUCT_FIELD (uint32_t,4,CS_SA_,intenable2)
STRUCT_FIELD (uint32_t,4,CS_SA_,interrupt2)
# endif
# if XCHAL_NUM_INTERRUPTS > 96
STRUCT_FIELD (uint32_t,4,CS_SA_,intenable3)
STRUCT_FIELD (uint32_t,4,CS_SA_,interrupt3)
# endif
#endif
#if XCHAL_HAVE_DEBUG
STRUCT_FIELD (uint32_t,4,CS_SA_,icount)
STRUCT_FIELD (uint32_t,4,CS_SA_,icountlevel)
STRUCT_FIELD (uint32_t,4,CS_SA_,debugcause)
// DDR not saved
# if (XCHAL_NUM_DBREAK > 0)
STRUCT_AFIELD(uint32_t,4,CS_SA_,dbreakc, XCHAL_NUM_DBREAK)
STRUCT_AFIELD(uint32_t,4,CS_SA_,dbreaka, XCHAL_NUM_DBREAK)
# endif
# if (XCHAL_NUM_IBREAK > 0)
STRUCT_AFIELD(uint32_t,4,CS_SA_,ibreaka, XCHAL_NUM_IBREAK)
STRUCT_FIELD (uint32_t,4,CS_SA_,ibreakenable)
# endif
#endif
#if (XCHAL_NUM_MISC_REGS > 0)
STRUCT_AFIELD(uint32_t,4,CS_SA_,misc,XCHAL_NUM_MISC_REGS)
#endif
#if XCHAL_HAVE_MEM_ECC_PARITY
STRUCT_FIELD (uint32_t,4,CS_SA_,mesr)
STRUCT_FIELD (uint32_t,4,CS_SA_,mecr)
STRUCT_FIELD (uint32_t,4,CS_SA_,mevaddr)
#endif

/*  XEA3 specific  */
#if XCHAL_HAVE_ISB
STRUCT_FIELD (uint32_t,4,CS_SA_,isb)
#endif
#if XCHAL_HAVE_ITB
STRUCT_FIELD (uint32_t,4,CS_SA_,itb)
#endif

/*  IRAM/DRAM  */
#if XCHAL_HAVE_IRAMCFG
STRUCT_AFIELD(uint32_t,4,CS_SA_,iramcfg,XCHAL_NUM_INSTRAM)
#endif
#if XCHAL_HAVE_DRAMCFG
STRUCT_AFIELD(uint32_t,4,CS_SA_,dramcfg,XCHAL_NUM_DATARAM)
#endif

/*  XEA3 interrupt controller state  */
#if XCHAL_HAVE_XEA3 && XCHAL_HAVE_INTERRUPTS
STRUCT_FIELD (uint32_t,4,CS_SA_,ic_globctrl)
STRUCT_FIELD (uint32_t,4,CS_SA_,ic_curpri)
STRUCT_AFIELD(uint32_t,4,CS_SA_,ic_ctrl,XCHAL_NUM_INTERRUPTS)
#endif

/*  TLB state  */
#if XCHAL_HAVE_MIMIC_CACHEATTR || XCHAL_HAVE_XLT_CACHEATTR
STRUCT_AFIELD(uint32_t,4,CS_SA_,tlbs,8*2)
#endif
#if XCHAL_HAVE_PTP_MMU
/*  Compute number of auto-refill (ARF) entries as max of I and D,
    to simplify TLB save logic.  On the unusual configs with
    ITLB ARF != DTLB ARF entries, we'll just end up
    saving/restoring some extra entries redundantly.  */
#  if XCHAL_DTLB_ARF_ENTRIES_LOG2 + XCHAL_ITLB_ARF_ENTRIES_LOG2 > 4
#   define ARF_ENTRIES	8
#  else
#   define ARF_ENTRIES	4
#  endif
STRUCT_FIELD (uint32_t,4,CS_SA_,ptevaddr)
STRUCT_FIELD (uint32_t,4,CS_SA_,rasid)
STRUCT_FIELD (uint32_t,4,CS_SA_,dtlbcfg)
STRUCT_FIELD (uint32_t,4,CS_SA_,itlbcfg)
/*** WARNING:  past this point, field offsets may be larger than S32I/L32I range ***/
STRUCT_AFIELD(uint32_t,4,CS_SA_,tlbs,((4*ARF_ENTRIES+4)*2+3)*2)
# if XCHAL_HAVE_SPANNING_WAY	/* MMU v3 */
STRUCT_AFIELD(uint32_t,4,CS_SA_,tlbs_ways56,(4+8)*2*2)
# endif
#endif
/* MPU state */
#if XCHAL_HAVE_MPU
STRUCT_AFIELD(uint32_t,4,CS_SA_,mpuentry,2*XCHAL_MPU_ENTRIES)
STRUCT_FIELD(uint32_t,4,CS_SA_,mpuvalid)
# if XCHAL_HAVE_CACHEADRDIS
STRUCT_FIELD (uint32_t,4,CS_SA_,cacheadrdis)
# endif
#endif

#if XCHAL_HAVE_IDMA
STRUCT_AFIELD(uint32_t,4,CS_SA_,idmaregs, (6*XCHAL_IDMA_NUM_CHANNELS))
#endif

/*  TIE state  */
/*  NOTE: NCP area is aligned to XCHAL_TOTAL_SA_ALIGN not XCHAL_NCP_SA_ALIGN,
    because the offsets of all subsequent coprocessor save areas are relative
    to the NCP save area.  */
#if XCHAL_NCP_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_TOTAL_SA_ALIGN,CS_SA_,ncp,XCHAL_NCP_SA_SIZE)
#endif
#if XCHAL_HAVE_CP
#if XCHAL_CP0_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP0_SA_ALIGN,CS_SA_,cp0,XCHAL_CP0_SA_SIZE)
#endif
#if XCHAL_CP1_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP1_SA_ALIGN,CS_SA_,cp1,XCHAL_CP1_SA_SIZE)
#endif
#if XCHAL_CP2_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP2_SA_ALIGN,CS_SA_,cp2,XCHAL_CP2_SA_SIZE)
#endif
#if XCHAL_CP3_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP3_SA_ALIGN,CS_SA_,cp3,XCHAL_CP3_SA_SIZE)
#endif
#if XCHAL_CP4_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP4_SA_ALIGN,CS_SA_,cp4,XCHAL_CP4_SA_SIZE)
#endif
#if XCHAL_CP5_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP5_SA_ALIGN,CS_SA_,cp5,XCHAL_CP5_SA_SIZE)
#endif
#if XCHAL_CP6_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP6_SA_ALIGN,CS_SA_,cp6,XCHAL_CP6_SA_SIZE)
#endif
#if XCHAL_CP7_SA_SIZE > 0
STRUCT_AFIELD_A(char,1,XCHAL_CP7_SA_ALIGN,CS_SA_,cp7,XCHAL_CP7_SA_SIZE)
#endif
#endif

STRUCT_END(XthalCoreState)

#endif /* XCHAL_HAVE_XEA2 || XCHAL_HAVE_XEA3 */

#if XCHAL_HAVE_XEA5

/* Just a placeholder for now FIXME */

STRUCT_BEGIN
STRUCT_FIELD (uint64_t,8,CS_SA_,dummy)
STRUCT_END(XthalCoreState)

#endif

/*  The following are part of non-coprocessor state (NCP):
 *
 *  acclo/acchi/mr0-3 (XCHAL_HAVE_MAC16)
 *  threadptr (XCHAL_HAVE_THREADPTR)
 *  scompare1 (XCHAL_HAVE_S32C1I)
 *  br0-3 (XCHAL_HAVE_BOOLEANS)
 */
/*  The following state is not saved:
 *  exccause
 *  excvaddr
 *  ddr
 */


#if !XCHAL_HAVE_FUNC_SAFETY


# if !defined(_ASMLANGUAGE) && !defined(__ASSEMBLER__)

#  ifdef __cplusplus
extern "C" {
#  endif

/* PSO API now in HAL; same functionality as prior API */
int32_t xthal_core_shutoff(uint32_t flags);
int32_t xthal_core_save(uint32_t flags, XthalCoreState *savearea, void *code);
void    xthal_core_restore(uint32_t retvalue, XthalCoreState *savearea);

/* SMP / Coherent LX Multicore Power Management (PSO) APIs.
 *
 * xthal_smp_self_*() 
 * - Functions that affect the state of the currently-running core
 *
 * xthal_smp_core_*()
 * - Functions that run on a power-manager core and affect the specified
 *   (different) core
 */
extern int32_t  xthal_smp_self_shutdown(XthalCoreState *savearea);
extern int32_t  xthal_smp_self_restore(XthalCoreState *savearea);
extern int32_t  xthal_smp_core_shutdown(uint32_t core_id, uint32_t preserve_mems);
extern uint32_t xthal_smp_core_shutdown_status(uint32_t core_id);
extern int32_t  xthal_smp_core_restore(uint32_t core_id);


#  ifdef __cplusplus
}
#  endif

# endif /* Assembly */

#endif /* !XCHAL_HAVE_FUNC_SAFETY */

#endif /* _XTHAL_CORE_STATE_H_ */
