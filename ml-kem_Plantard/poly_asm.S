#include "params.h"

#define poly_add KYBER_NAMESPACE(poly_add)
#define poly_sub KYBER_NAMESPACE(poly_sub)

  .syntax        unified
  .thumb

  .text
  .align         2
  .macro         POLY_ADD_GROUP
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  .endm

  .macro         POLY_SUB_GROUP
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  .endm

  .global        poly_add
  .type          poly_add, %function
poly_add:
  orr            r12, r0, r1
  orr            r12, r12, r2
  tst            r12,                      #3
  bne            .Lpoly_add_unaligned
  push           {r4-r11, lr}
  movs           r3,                       #2
.Lpoly_add:
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  sadd16         r4, r4, r8
  sadd16         r5, r5, r9
  sadd16         r6, r6, r10
  sadd16         r7, r7, r11
  stmia          r0!, {r4-r7}
  .rept          8
  POLY_ADD_GROUP
  .endr
  subs           r3, r3,                   #1
  bne            .Lpoly_add
  pop            {r4-r11, pc}
.Lpoly_add_unaligned:
  push           {r4, lr}
  movw           r3,                       #256
.Lpoly_add_unaligned_loop:
  ldrsh          r12, [r1],                #2
  ldrsh          r4, [r2],                 #2
  add            r12, r12, r4
  strh           r12, [r0],                #2
  subs           r3, r3,                   #1
  bne            .Lpoly_add_unaligned_loop
  pop            {r4, pc}
  .size          poly_add, .-poly_add

  .align         2
  .global        poly_sub
  .type          poly_sub, %function
poly_sub:
  orr            r12, r0, r1
  orr            r12, r12, r2
  tst            r12,                      #3
  bne            .Lpoly_sub_unaligned
  push           {r4-r11, lr}
  movs           r3,                       #2
.Lpoly_sub:
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  ldmia          r1!, {r4-r7}
  ldmia          r2!, {r8-r11}
  ssub16         r4, r4, r8
  ssub16         r5, r5, r9
  ssub16         r6, r6, r10
  ssub16         r7, r7, r11
  stmia          r0!, {r4-r7}
  .rept          8
  POLY_SUB_GROUP
  .endr
  subs           r3, r3,                   #1
  bne            .Lpoly_sub
  pop            {r4-r11, pc}
.Lpoly_sub_unaligned:
  push           {r4, lr}
  movw           r3,                       #256
.Lpoly_sub_unaligned_loop:
  ldrsh          r12, [r1],                #2
  ldrsh          r4, [r2],                 #2
  sub            r12, r12, r4
  strh           r12, [r0],                #2
  subs           r3, r3,                   #1
  bne            .Lpoly_sub_unaligned_loop
  pop            {r4, pc}
  .size          poly_sub, .-poly_sub
