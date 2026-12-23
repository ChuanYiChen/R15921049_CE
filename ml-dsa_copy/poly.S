#include "params.h"

  .syntax          unified
  .thumb
  .text

  .macro           POLY_BINARY name, first_operation, operation
  .align           1
  .global          \name
  .type            \name, %function
\name:
  push.w           {r4-r10}
  movs             r7,                                          #(N / 4)
1:
  ldmia            r1!, {r3-r6}
  ldmia            r2!, {r8-r10, r12}
  \first_operation r3, r3, r8
  \operation       r4, r4, r9
  \operation       r5, r5, r10
  \operation       r6, r6, r12
  stmia            r0!, {r3-r6}
  subs             r7, r7,                                      #1
  bne              1b
  pop.w            {r4-r10}
  bx               lr
  .size            \name, .-\name
  .endm

  POLY_BINARY      DILITHIUM_NAMESPACE(poly_add), add, add
  POLY_BINARY      DILITHIUM_NAMESPACE(poly_sub), subs, sub
