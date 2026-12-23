#include "params.h"

#define ntt KYBER_NAMESPACE(ntt)
#define zetas KYBER_NAMESPACE(zetas)

  .syntax  unified
  .thumb

  .text
  .align   2
  .macro   NTT_PAIR
  ldr      r0, [r8]
  ldr      r1, [r9]
  smulbb   r2, r1, r10
  smultb   lr, r1, r10
  smulbb   r1, r2, r12
  smlabb   r2, r1, r11, r2
  asrs     r2, r2,           #16
  smulbb   r1, lr, r12
  smlabb   lr, r1, r11, lr
  asr      lr, lr,           #16
  pkhbt    r1, r2, lr, lsl   #16
  sadd16   r2, r0, r1
  ssub16   lr, r0, r1
  str      r2, [r8],         #4
  str      lr, [r9],         #4
  .endm

  .global  ntt
  .type    ntt, %function
ntt:
  stmdb    sp!, {r4-r11, lr}
  mov      r4, r0
  add      r6, r4,           #512
  ldr      r7, =zetas+2
  movs     r5,               #128
  movw     r11,              #62207 //-q modR
  movw     r12,              #62209 //q^-1 modR

.Lntt_stage:
  mov      r8, r4
.Lntt_block:
  ldrsh    r10, [r7],        #2
  add      r9, r8, r5, lsl   #1
  lsrs     r3, r5,           #4
.Lntt_butterfly:
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR

  subs     r3, r3,           #1
  bne      .Lntt_butterfly

  add      r8, r8, r5, lsl   #1
  cmp      r8, r6
  blo      .Lntt_block
  lsrs     r5, r5,           #1
  cmp      r5,               #16
  bhs      .Lntt_stage

.Lntt_len8_stage:
  mov      r8, r4
.Lntt_len8_block:
  ldrsh    r10, [r7],        #2
  add      r9, r8, r5, lsl   #1
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  NTT_PAIR
  add      r8, r8, r5, lsl   #1
  cmp      r8, r6
  blo      .Lntt_len8_block
  lsrs     r5, r5,           #1

.Lntt_len4_stage:
  mov      r8, r4
.Lntt_len4_block:
  ldrsh    r10, [r7],        #2
  add      r9, r8, r5, lsl   #1
  NTT_PAIR
  NTT_PAIR
  add      r8, r8, r5, lsl   #1
  cmp      r8, r6
  blo      .Lntt_len4_block
  lsrs     r5, r5,           #1

.Lntt_last_stage:
  mov      r8, r4
.Lntt_last_block:
  ldrsh    r10, [r7],        #2
  add      r9, r8, r5, lsl   #1
  NTT_PAIR
  add      r8, r8, r5, lsl   #1
  cmp      r8, r6
  blo      .Lntt_last_block

  ldmia    sp!, {r4-r11, pc}
  .size    ntt, .-ntt

  .ltorg
