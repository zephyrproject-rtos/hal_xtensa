/*
 * xtensa-types.h  --  General type definitions and macros.
 */

/*
 * Copyright (c) 2002-2018 Cadence Design Systems, Inc.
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

#ifndef XTENSA_TYPES_H
#define XTENSA_TYPES_H


/* Helper macro to convert a defined constant into a string. */
#ifndef XTSTR
#define I_XTSTR(x)      #x
#define XTSTR(x)        I_XTSTR(x)
#endif


#if defined (_ASMLANGUAGE) || defined (__ASSEMBLER__)

/* Redefine stdint.h macros for assembler. */
// PRQA S 4620 ++ # begin-suppress MISRA RULE-21.1 "It is necessary to redefine these to enable assembly code to compile."
#define INT8_C(x)       x
#define UINT8_C(x)      x
#define INT16_C(x)      x
#define UINT16_C(x)     x
#define INT32_C(x)      x
#define UINT32_C(x)     x
#define INT64_C(x)      x
#define UINT64_C(x)     x
// PRQA S 4620 -- # begin-suppress MISRA RULE-21.1 "It is necessary to redefine these to enable assembly code to compile."

#define XT_INT8(x)      x
#define XT_UINT8(x)     x
#define XT_INT16(x)     x
#define XT_UINT16(x)    x
#define XT_INT32(x)     x
#define XT_UINT32(x)    x
#define XT_INT64(x)     x
#define XT_UINT64(x)    x

#else

#include <stdint.h>

#define XT_INT8(x)      ((int8_t)(x))
#define XT_UINT8(x)     ((uint8_t)(x))
#define XT_INT16(x)     ((int16_t)(x))
#define XT_UINT16(x)    ((uint16_t)(x))
#define XT_INT32(x)     ((int32_t)(x))
#define XT_UINT32(x)    ((uint32_t)(x))
#define XT_INT64(x)     ((int64_t)(x))
#define XT_UINT64(x)    ((uint64_t)(x))

#if defined (__LP64__)
#define XT_LONG         int64_t
#define XT_ULONG        uint64_t
#else
#define XT_LONG         int32_t
#define XT_ULONG        uint32_t
#endif

/* Adapt inline spec for older and newer versions of C standard. */
#if (__STDC_VERSION__ >= 199901L) || defined (__cplusplus)
#define XT_INLINE       __attribute__((always_inline)) static inline
#else
#define XT_INLINE       __attribute__((always_inline)) static __inline__
#endif

/* This macro is used to mark unused function parameters and suppress warnings
   from compiler / MISRA checker.
 */
#define UNUSED(x)       ((void)(x))

#endif

#endif // XTENSA_TYPES_H
