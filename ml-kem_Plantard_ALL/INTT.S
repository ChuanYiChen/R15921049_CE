#include "params.h"

  .syntax           unified
  .thumb

  .text
  .align            2

  @                 r10 is the inverse twiddle; lr holds the Plantard encoding of 1.
  .macro            PLANTARD_INV_PAIR
  ldr               r0, [r8],                                                                  #4
  ldr               r1, [r9],                                                                  #4
  sadd16            r2, r0, r1
  ssub16            r3, r1, r0

  smulwb            r0, lr, r2
  smlabb            r0, r0, r11, r12
  asr               r0, r0,                                                                    #16
  smulwt            r1, lr, r2
  smlabb            r1, r1, r11, r12
  asr               r1, r1,                                                                    #16
  pkhbt             r0, r0, r1, lsl                                                            #16

  smulwb            r1, r10, r3
  smlabb            r1, r1, r11, r12
  asr               r1, r1,                                                                    #16
  smulwt            r2, r10, r3
  smlabb            r2, r2, r11, r12
  asr               r2, r2,                                                                    #16
  pkhbt             r1, r1, r2, lsl                                                            #16

  str               r0, [r8,                                                                   #-4]
  str               r1, [r9,                                                                   #-4]
  .endm

  .global           KYBER_NAMESPACE(invntt)
  .type             KYBER_NAMESPACE(invntt), %function
  .thumb_func
KYBER_NAMESPACE(invntt):
  push              {r4-r11, lr}

  add               r6, r0,                                                                    #512
  movs              r4,                                                                        #2
  ldr               r7, =KYBER_NAMESPACE(plantard_zetas)
  add               r7, r7,                                                                    #508
  ldr               r2, =KYBER_NAMESPACE(plantard_zetas)
  ldr               lr, [r2]
  movw              r11,                                                                       #3329
  movw              r12,                                                                       #26632

1:
  sub               r8, r6,                                                                    #512
2:
  ldr               r10, [r7],                                                                 #-4
  add               r9, r8, r4, lsl                                                            #1
  cmp               r4,                                                                        #8
  blo               4f
  mov               r5, r4, lsr                                                                #3
3:
  .rept             4
  PLANTARD_INV_PAIR
  .endr
  subs              r5, r5,                                                                    #1
  bne               3b
  b                 5f

4:
  mov               r5, r4, lsr                                                                #1
6:
  PLANTARD_INV_PAIR
  subs              r5, r5,                                                                    #1
  bne               6b

5:
  mov               r8, r9
  cmp               r8, r6
  blo               2b

  lsls              r4, r4,                                                                    #1
  cmp               r4,                                                                        #128
  bls               1b

  @                 The reference fqmul(..., 1441) applies R/128, which is 512 mod q.
  ldr               lr, =KYBER_NAMESPACE(plantard_inv_scale)
  ldr               lr, [lr]
  sub               r8, r6,                                                                    #512
  movs              r5,                                                                        #128
7:
  ldr               r0, [r8],                                                                  #4
  smulwb            r1, lr, r0
  smlabb            r1, r1, r11, r12
  asr               r1, r1,                                                                    #16
  smulwt            r2, lr, r0
  smlabb            r2, r2, r11, r12
  asr               r2, r2,                                                                    #16
  pkhbt             r1, r1, r2, lsl                                                            #16
  str               r1, [r8,                                                                   #-4]
  subs              r5, r5,                                                                    #1
  bne               7b

  pop               {r4-r11, pc}
  .size             KYBER_NAMESPACE(invntt), .-KYBER_NAMESPACE(invntt)

  .section          .rodata
  .align            2
  .global           KYBER_NAMESPACE(plantard_inv_scale)
  .type             KYBER_NAMESPACE(plantard_inv_scale), %object
KYBER_NAMESPACE(plantard_inv_scale):
  @                 round(512 * 2^32 / 3329)
  .word             660565712
  .size             KYBER_NAMESPACE(plantard_inv_scale), .-KYBER_NAMESPACE(plantard_inv_scale)

  .section          .note.GNU-stack,"",%progbits
