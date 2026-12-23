#include "params.h"

.syntax unified
.thumb
.text

#ifdef DBENCH
#define POLY_CADDQ_SYMBOL DILITHIUM_NAMESPACE(poly_caddq_asm)
#define POLY_SHIFTL_SYMBOL DILITHIUM_NAMESPACE(poly_shiftl_asm)
#else
#define POLY_CADDQ_SYMBOL DILITHIUM_NAMESPACE(poly_caddq)
#define POLY_SHIFTL_SYMBOL DILITHIUM_NAMESPACE(poly_shiftl)
#endif

.align 1
.global POLY_CADDQ_SYMBOL
.type POLY_CADDQ_SYMBOL, %function
POLY_CADDQ_SYMBOL:
  push {r4-r5}
  movw r12, #((Q) & 0xffff)
  movt r12, #((Q) >> 16)
  movs r1, #(N / 4)
1:
  ldmia r0, {r2-r5}
  cmp r2, #0
  it mi
  addmi r2, r2, r12
  cmp r3, #0
  it mi
  addmi r3, r3, r12
  cmp r4, #0
  it mi
  addmi r4, r4, r12
  cmp r5, #0
  it mi
  addmi r5, r5, r12
  stmia r0!, {r2-r5}
  subs r1, r1, #1
  bne 1b
  pop {r4-r5}
  bx lr
.size POLY_CADDQ_SYMBOL, .-POLY_CADDQ_SYMBOL

.align 1
.global POLY_SHIFTL_SYMBOL
.type POLY_SHIFTL_SYMBOL, %function
POLY_SHIFTL_SYMBOL:
  push {r4-r5}
  movs r1, #(N / 4)
1:
  ldmia r0, {r2-r5}
  lsls r2, r2, #D
  lsls r3, r3, #D
  lsls r4, r4, #D
  lsls r5, r5, #D
  stmia r0!, {r2-r5}
  subs r1, r1, #1
  bne 1b
  pop {r4-r5}
  bx lr
.size POLY_SHIFTL_SYMBOL, .-POLY_SHIFTL_SYMBOL
