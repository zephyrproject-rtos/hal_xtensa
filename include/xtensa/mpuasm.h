/*
 * Copyright (c) 2016-2025 Cadence Design Systems, Inc.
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

#ifndef _MPUASM_H_
#define _MPUASM_H_
#include <xtensa/config/core.h>

/* Core configurations generated before RJ-2026.6 do not define it */
#ifndef XCHAL_MPU_SEGMENT_BITS
#define XCHAL_MPU_SEGMENT_BITS	5
#endif

/*
 * Macro for writing MPU map.
 * 
 * Parameters:
 * 	a_map			=>  address register containing pointer to MPU map
 * 	a_num_entries		=>  number of entries in the forementioned map
 * 	a_temp1, a_temp2.	=>  address register temporaries
 * 	a_temp3, a_temp4   
 */

.macro mpu_write_map a_map, a_num_entries, a_temp1, a_temp2, a_temp3, a_temp4, a_temp5, a_temp6, a_temp7, a_temp8
#if XCHAL_HAVE_MPU
	movi	\a_temp1, 0
#if XCHAL_HAVE_CACHEADRDIS
	wsr.cacheadrdis \a_temp1 // enable the cache in all regions
#endif
	j	1f
#if (XCHAL_MPU_ENTRIES > 32)
	.align 16 // This is done to make sure wsr and isync in same cache line
1:
	wsr.mpuenb	\a_temp1	// disable all foreground entries
	wsr.mpuenb1	\a_temp1	// lowest first and highest last
#else
	.align 8  // This is done to make sure wsr and isync in same cache line
1:
	wsr.mpuenb	\a_temp1	// disable all foreground entries
#endif
	isync				// writing mpuenb needs sync
#if XCHAL_MPU_LOCK
	// Write the specified map.  Any remaining mpu entries
	// XCHAL_MPU_ENTRIES - a_num_entries
	// are written with the last entry in the specified map
	// (a_map[a_num_entries - 1]).
	// These entries are initially written with the enable bit and lock bit
	// cleared (the actual enable bits are stored in \a_temp1.
	//
	// Then all enable bits are set by writing the mpuenb register.
	//
	// Then the are written again to set the lock bits

	// a_temp1 => enable bits
	// a_temp2 => working index
	// a_temp3 => pointer to working entry
	// a_temp4 => at entry as read from memory  (with index bits cleared)
	// a_temp5 => as entry as read frmom memory (with lock bit cleared)
	// a_temp6 => scratch
	// a_temp7 => scratch
	// a_temp8 => scratch; only used when (XCHAL_MPU_ENTRIES > 32)
	movi    \a_temp2, 0
	movi    \a_temp3, XCHAL_MPU_ENTRIES
1:
	bge     \a_temp2, \a_num_entries, 2f
	addx8   \a_temp7, \a_temp2, \a_map
.begin	no-schedule
	l32i    \a_temp5, \a_temp7, 0        // get as (vstart, lock, enable)
	l32i    \a_temp4, \a_temp7, 4        // get at (rights, memtype, entry)
.end	no-schedule

	extui   \a_temp6, \a_temp4, 0, XCHAL_MPU_SEGMENT_BITS // entry index portion
	xor     \a_temp4, \a_temp4, \a_temp6 // zero it
2:
	extui   \a_temp6, \a_temp5, 0, 2     // extract lock and enable bits
	xor     \a_temp7, \a_temp5, \a_temp6 // zero lock and enable bits
	or      \a_temp6, \a_temp4, \a_temp2 // or in entry field
	wptlb   \a_temp6, \a_temp7           // write to MPU
	slli    \a_temp7, \a_temp5, 31       // shift 'as' to put enable in MSB
	srli    \a_temp1, \a_temp1, 1        // shift existing bit mask
	or      \a_temp1, \a_temp1, \a_temp7 // or in the enable bit
	addi    \a_temp2, \a_temp2, 1        // increment entry
#if XCHAL_MPU_ENTRIES > 32
	beqi    \a_temp2, 32, 32f            // first 32 entries complete
#endif
	bne     \a_temp2, \a_temp3, 1b       // continue throuh MPU
#define MPU_ENTRIES_M32     (XCHAL_MPU_ENTRIES & 31)
#if (MPU_ENTRIES_M32 != 0)
	// The enable bits are accumulated in the MSB of \a_temp1
	// if the number of MPU entries is not a multiple of 32,
    // then we need to right shift because only the lower order
    // bits of MPUENB are relevant.
    // E.g. If MPU has 24 entries we shift accumulated MPUENB 24 bits right
    // NOTE: assembler will convert to extui for shifts >= 16
	srli	\a_temp1, \a_temp1, (32 - MPU_ENTRIES_M32)
#endif
	j	1f
#if XCHAL_MPU_ENTRIES > 32
32:
	mov     \a_temp8, \a_temp1           // save lower 32 enable bits
	movi    \a_temp1, 0                  // reset bit mask for upper 32
	j	1b
#endif
	.align 16 // This is done to make sure wsr and isync in same cache line
1:
#if XCHAL_MPU_ENTRIES > 32
	wsr.mpuenb1 \a_temp1                 // enable higher entries first to avoid
	wsr.mpuenb  \a_temp8                 // temporarily missing region endpoints
#else
	wsr.mpuenb  \a_temp1
#endif
	isync                                // writing mpuenb needs sync
	/* We need to do a final loop through the entries and rewrite the entries
	 * to get the lock bits set.  The original entry table and size is saved
	 * in a_temp6 and a_temp7 respectivly.
	 */
	mov     \a_temp2, \a_num_entries
	addx8   \a_temp3, \a_num_entries, \a_map
3:
.begin  no-schedule
	addi    \a_temp2, \a_temp2, -1
	addi    \a_temp3, \a_temp3, -8
	l32i    \a_temp4, \a_temp3, 4        // get at (acc.rights, memtype)
	l32i    \a_temp5, \a_temp3, 0        // get as (vstart, valid)
.end    no-schedule
	extui   \a_temp6, \a_temp4, 0, XCHAL_MPU_SEGMENT_BITS // entry index portion
	xor     \a_temp4, \a_temp4, \a_temp6 // zero it
	or      \a_temp6, \a_temp4, \a_temp2 // or in entry field
	wptlb   \a_temp6, \a_temp5           // write to MPU
	bnez    \a_temp2, 3b
#else
	// Clear out the unused entries.
	//
	// Currently we are clearing out all the entries because currently
	// the entries must be ordered even if they are all disabled.
	// If out of order entries were permitted when all are disabled,
	// performance could be improved by clearing XCHAL_MPU_ENTRIES - n
	// (n = number of entries) rather than XCHAL_MPU_ENTRIES - 1 entries.
	//
	movi	\a_temp2, 0
	movi	\a_temp3, XCHAL_MPU_ENTRIES - 1
	j	1f
	.align 16 // this alignment is done to ensure that
1:
	memw     // todo currently wptlb must be preceeded by a memw.  The instructions must
	// be aligned to ensure that both are in the same cache line.  These statements should be
	// properly conditionalized when that restriction is removed from the HW
	wptlb	\a_temp2, \a_temp1
        isync
	addi	\a_temp2, \a_temp2, 1
	bltu	\a_temp2, \a_temp3, 1b

        // Write the new entries.
	//
	beqz	\a_num_entries, 4f				// if no entries, skip loop
	addx8	\a_map, \a_num_entries, \a_map			// compute end of provided map
	j		3f
	.align 16
2:	memw     // todo currently wptlb must be preceeded by a memw.  The instructions must
	// be aligned to ensure that both are in the same cache line.  These statements should be
	// properly conditionalized when that restriction is removed from the HW
	wptlb	\a_temp2, \a_temp4
        isync
	addi	\a_temp3, \a_temp3, -1
	beqz	\a_num_entries, 4f		// loop until done
3:	addi	\a_map, \a_map, -8
	.begin	no-schedule
	l32i	\a_temp2, \a_map, 4			// get at (acc.rights, memtype)
	l32i	\a_temp4, \a_map, 0			// get as (vstart, valid)
	.end	no-schedule
	addi	\a_num_entries, \a_num_entries, -1
	extui	\a_temp1, \a_temp2, 0, XCHAL_MPU_SEGMENT_BITS	// entry index portion
	xor	\a_temp2, \a_temp2, \a_temp1			// zero it
	or	\a_temp2, \a_temp2, \a_temp3			// set index = \a_temp3
	j	2b
4:
#endif
#endif
.endm

/*
 * Macro for reading MPU map
 * 
 * Parameters:
 * 	a_map_ptr			=> address register pointing to memory where map is written
 * 	a_temp1, a_temp2	=> address register temporaries 
 */
.macro mpu_read_map a_map_ptr, a_temp1, a_temp2
#if XCHAL_HAVE_MPU
	movi	\a_temp1, XCHAL_MPU_ENTRIES // set index to last entry + 1
	addx8	\a_map_ptr, \a_temp1, \a_map_ptr // set map ptr to last entry + 1
1:	addi	\a_temp1, \a_temp1, -1 // decrement index
	addi	\a_map_ptr, \a_map_ptr, -8 // decrement index
	rptlb0	\a_temp2, \a_temp1 // read 1/2 of entry
	s32i	\a_temp2, \a_map_ptr, 0 // write 1/2 of entry
	rptlb1	\a_temp2,	\a_temp1
	s32i	\a_temp2, \a_map_ptr, 4
	bnez	\a_temp1, 1b // loop until done
#endif
	.endm

#endif
