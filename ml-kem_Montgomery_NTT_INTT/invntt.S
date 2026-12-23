#include "params.h"

#define invntt KYBER_NAMESPACE(invntt)
#define zetas KYBER_NAMESPACE(zetas)

    .syntax          unified
    .thumb

    .text
    .align           2
    /*               Each pair computes Montgomery-reduced sum and difference. */
    .macro           INVNTT_BUTTERFLY
    ldrsh            r0, [r8]
    ldrsh            r1, [r9]
    add              r2, r0, r1
    sub              r1, r1, r0
    smulbb           r0, r2, r6
    smulbb           lr, r0, r12
    smlabb           r2, lr, r11, r0
    asr              r2, r2,                                                      #16
    smulbb           r0, r10, r1
    smulbb           r1, r0, r12
    smlabb           r0, r1, r11, r0
    asr              r0, r0,                                                      #16
    strh             r2, [r8],                                                    #2
    strh             r0, [r9],                                                    #2
    .endm

    .global          invntt
    .type            invntt, %function
    .thumb_func
invntt:
    stmdb            sp!, {r4-r11, lr}
    add              r4, r0,                                                      #512
    ldr              r7, =zetas+254
    movs             r5,                                                          #2
    movw             r6,                                                          #64492 /* R mod q*/
    movw             r11,                                                         #62207 /* -q mod R */
    movw             r12,                                                         #62209 /* q^-1 mod R */

.Linvntt_stage:
    sub              r8, r4,                                                      #512
.Linvntt_block:
    ldrsh            r10, [r7]
    subs             r7, r7,                                                      #2
    add              r9, r8, r5, lsl                                              #1
    lsrs             r3, r5,                                                      #1
.Linvntt_butterfly:
    INVNTT_BUTTERFLY
    INVNTT_BUTTERFLY
    subs             r3, r3,                                                      #1
    bne              .Linvntt_butterfly

    add              r8, r8, r5, lsl                                              #1
    cmp              r8, r4
    blo              .Linvntt_block
    lsls             r5, r5,                                                      #1
    cmp              r5,                                                          #256
    blo              .Linvntt_stage

    sub              r8, r4,                                                      #512
    movw             r5,                                                          #62207 //-q mod R
    movw             r10,                                                         #1441 //R^2 / 128 mod q
    movs             r3,                                                          #128
.Linvntt_tomont:
    ldr              r0, [r8]
    smulbb           r1, r0, r10
    smultb           lr, r0, r10
    smulbb           r2, r1, r12
    smlabb           r1, r2, r5, r1
    asr              r1, r1,                                                      #16
    smulbb           r2, lr, r12
    smlabb           lr, r2, r5, lr
    asr              lr, lr,                                                      #16
    pkhbt            r2, r1, lr, lsl                                              #16
    str              r2, [r8],                                                    #4
    subs             r3, r3,                                                      #1
    bne              .Linvntt_tomont

    ldmia            sp!, {r4-r11, pc}
    .size            invntt, .-invntt

    .ltorg
