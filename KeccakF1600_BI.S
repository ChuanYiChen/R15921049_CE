    .syntax                      unified
    .cpu                         cortex-m4
    .thumb

    .global                      KeccakF1600
    .global                      KeccakF1600_StatePermute
    .type                        KeccakF1600, %function
    .type                        KeccakF1600_StatePermute, %function

    .align                       2

    /*                           Store a bit-interleaved lane after its rho rotation */
    .macro                       RHO_PI_STORE_BI lo, hi, target, shift
    .if                          \shift == 0
    strd                         \lo, \hi, [sp,                                                                    #(\target*8)]
    .elseif                      \shift == 1
    ror                          r8, \hi,                                                                          #31
    strd                         r8, \lo, [sp,                                                                     #(\target*8)]
    .elseif                      \shift == 63
    ror                          r8, \lo,                                                                          #1
    strd                         \hi, r8, [sp,                                                                     #(\target*8)]
    .elseif                      ((\shift / 2) * 2) == \shift
    ror                          \lo, \lo,                                                                         #(32 - (\shift / 2))
    ror                          \hi, \hi,                                                                         #(32 - (\shift / 2))
    strd                         \lo, \hi, [sp,                                                                    #(\target*8)]
    .else
    ror                          r8, \hi,                                                                          #(31 - ((\shift - 1) / 2))
    ror                          r9, \lo,                                                                          #(32 - ((\shift - 1) / 2))
    strd                         r8, r9, [sp,                                                                      #(\target*8)]
    .endif
    .endm

    /*                           Load and transform one lane. */
    .macro                       THETA_RHO_BI lane, target, shift
    ldrd                         r0, r1, [r4,                                                                      #(\lane*8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    RHO_PI_STORE_BI              r0, r1, \target, \shift
    .endm

    /*                           Load two lanes before consuming either load result. */
    .macro                       THETA_RHO_BI_PAIR lane0, target0, shift0, lane1, target1, shift1
    ldrd                         r0, r1, [r4,                                                                      #(\lane0*8)]
    ldrd                         r6, r7, [r4,                                                                      #(\lane1*8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r6, r6, r2
    eors                         r7, r7, r3
    RHO_PI_STORE_BI              r0, r1, \target0, \shift0
    RHO_PI_STORE_BI              r6, r7, \target1, \shift1
    .endm

    .macro                       THETA_RHO_BI_PAIR_D lane0, target0, shift0, lane1, target1, shift1
    ldrd                         r0, r1, [r4,                                                                      #(\lane0*8)]
    ldrd                         r6, r7, [r4,                                                                      #(\lane1*8)]
    eors                         r2, r2, r9, ror                                                                   #31
    eors                         r3, r3, r8
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r6, r6, r2
    eors                         r7, r7, r3
    RHO_PI_STORE_BI              r0, r1, \target0, \shift0
    RHO_PI_STORE_BI              r6, r7, \target1, \shift1
    .endm

    /*                           r6/r7 hold the next column's y=0 lane from its previous-column prefetch. */
    .macro                       THETA_RHO_BI_PAIR_PREFETCH_D lane1, target0, shift0, target1, shift1
    ldrd                         r0, r1, [r4,                                                                      #(\lane1*8)]
    eors                         r2, r2, r9, ror                                                                   #31
    eors                         r3, r3, r8
    eors                         r6, r6, r2
    eors                         r7, r7, r3
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    RHO_PI_STORE_BI              r6, r7, \target0, \shift0
    RHO_PI_STORE_BI              r0, r1, \target1, \shift1
    .endm

    /*                           Fetch the next column's y=0 lane while finishing this column's y=4 lane. */
    .macro                       THETA_RHO_BI_PREFETCH lane, target, shift, next_lane
    ldrd                         r0, r1, [r4,                                                                      #(\lane*8)]
    ldrd                         r6, r7, [r4,                                                                      #(\next_lane*8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    RHO_PI_STORE_BI              r0, r1, \target, \shift
    .endm

    /*                           Load parity pairs; the first lane pair completes D[x] after independent loads. */
    .macro                       LOAD_D_INPUTS_BI prev, next
    ldrd                         r2, r3, [sp,                                                                      #(200+\prev*8)]
    ldrd                         r8, r9, [sp,                                                                      #(200+\next*8)]
    .endm

    /*                           Chi non-linear row step */
    .macro                       CHI_ROW row
    .if                          \row == 0
    mov                          r5, sp
    .else
    add.w                        r5, sp,                                                                           #(\row*40)
    .endif
    ldmia.w                      r5, {r0-r3, r6-r11}
    bics                         r12, r6, r2
    eors                         r12, r12, r0
    bics                         r5, r7, r3
    eors                         r5, r5, r1
    strd                         r12, r5, [r4,                                                                     #(\row*40)]
    bics                         r12, r8, r6
    eors                         r12, r12, r2
    bics                         r5, r9, r7
    eors                         r5, r5, r3
    strd                         r12, r5, [r4,                                                                     #(\row*40+8)]
    bics                         r12, r10, r8
    eors                         r12, r12, r6
    bics                         r5, r11, r9
    eors                         r5, r5, r7
    strd                         r12, r5, [r4,                                                                     #(\row*40+16)]
    bics                         r12, r0, r10
    eors                         r12, r12, r8
    bics                         r5, r1, r11
    eors                         r5, r5, r9
    strd                         r12, r5, [r4,                                                                     #(\row*40+24)]
    bics                         r12, r2, r0
    eors                         r12, r12, r10
    bics                         r5, r3, r1
    eors                         r5, r5, r11
    strd                         r12, r5, [r4,                                                                     #(\row*40+32)]
    .endm

    /*                           Convert one standard lane to (even, odd) bit-interleaved words. */
    .macro                       INTERLEAVE_LANE check
    ldrd                         r0, r1, [r5]
    .if                          \check
    cmp                          r5, r11
    .endif
    and                          r2, r0, r6
    and                          r3, r1, r6
    and                          r0, r6, r0, lsr                                                                   #1
    and                          r1, r6, r1, lsr                                                                   #1

    orr                          r2, r2, r2, lsr                                                                   #1
    orr                          r3, r3, r3, lsr                                                                   #1
    orr                          r0, r0, r0, lsr                                                                   #1
    orr                          r1, r1, r1, lsr                                                                   #1
    and                          r2, r2, r7
    and                          r3, r3, r7
    and                          r0, r0, r7
    and                          r1, r1, r7

    orr                          r2, r2, r2, lsr                                                                   #2
    orr                          r3, r3, r3, lsr                                                                   #2
    orr                          r0, r0, r0, lsr                                                                   #2
    orr                          r1, r1, r1, lsr                                                                   #2
    and                          r2, r2, r8
    and                          r3, r3, r8
    and                          r0, r0, r8
    and                          r1, r1, r8

    orr                          r2, r2, r2, lsr                                                                   #4
    orr                          r3, r3, r3, lsr                                                                   #4
    orr                          r0, r0, r0, lsr                                                                   #4
    orr                          r1, r1, r1, lsr                                                                   #4
    and                          r2, r2, r9
    and                          r3, r3, r9
    and                          r0, r0, r9
    and                          r1, r1, r9

    orr                          r2, r2, r2, lsr                                                                   #8
    orr                          r3, r3, r3, lsr                                                                   #8
    orr                          r0, r0, r0, lsr                                                                   #8
    orr                          r1, r1, r1, lsr                                                                   #8
    /*                           Pack the compacted high halves into the upper 16 bits. */
    bfi                          r2, r3,                                                                           #16, #16
    bfi                          r0, r1,                                                                           #16, #16
    strd                         r2, r0, [r5],                                                                     #8
    .endm

    /*                           Convert one (even, odd) lane back to its standard 64-bit form. */
    .macro                       DEINTERLEAVE_LANE check
    ldrd                         r2, r0, [r5]
    .if                          \check
    cmp                          r5, r11
    .endif
    lsr                          r3, r2,                                                                           #16
    lsr                          r1, r0,                                                                           #16
    uxth                         r2, r2
    uxth                         r0, r0

    orr                          r2, r2, r2, lsl                                                                   #8
    orr                          r3, r3, r3, lsl                                                                   #8
    orr                          r0, r0, r0, lsl                                                                   #8
    orr                          r1, r1, r1, lsl                                                                   #8
    and                          r2, r2, r9
    and                          r3, r3, r9
    and                          r0, r0, r9
    and                          r1, r1, r9

    orr                          r2, r2, r2, lsl                                                                   #4
    orr                          r3, r3, r3, lsl                                                                   #4
    orr                          r0, r0, r0, lsl                                                                   #4
    orr                          r1, r1, r1, lsl                                                                   #4
    and                          r2, r2, r8
    and                          r3, r3, r8
    and                          r0, r0, r8
    and                          r1, r1, r8

    orr                          r2, r2, r2, lsl                                                                   #2
    orr                          r3, r3, r3, lsl                                                                   #2
    orr                          r0, r0, r0, lsl                                                                   #2
    orr                          r1, r1, r1, lsl                                                                   #2
    and                          r2, r2, r7
    and                          r3, r3, r7
    and                          r0, r0, r7
    and                          r1, r1, r7

    orr                          r2, r2, r2, lsl                                                                   #1
    orr                          r3, r3, r3, lsl                                                                   #1
    orr                          r0, r0, r0, lsl                                                                   #1
    orr                          r1, r1, r1, lsl                                                                   #1
    and                          r2, r2, r6
    and                          r3, r3, r6
    and                          r0, r0, r6
    and                          r1, r1, r6

    orr                          r0, r2, r0, lsl                                                                   #1
    orr                          r1, r3, r1, lsl                                                                   #1
    strd                         r0, r1, [r5],                                                                     #8
    .endm

    /*                           Assemble-time bit-interleaved 64-bit round constant */
    .macro                       RC64 lo, hi
    .set                         _e0, (\lo) & 0x55555555
    .set                         _e0, (_e0 | (_e0 >> 1)) & 0x33333333
    .set                         _e0, (_e0 | (_e0 >> 2)) & 0x0f0f0f0f
    .set                         _e0, (_e0 | (_e0 >> 4)) & 0x00ff00ff
    .set                         _e0, (_e0 | (_e0 >> 8)) & 0x0000ffff
    .set                         _e1, (\hi) & 0x55555555
    .set                         _e1, (_e1 | (_e1 >> 1)) & 0x33333333
    .set                         _e1, (_e1 | (_e1 >> 2)) & 0x0f0f0f0f
    .set                         _e1, (_e1 | (_e1 >> 4)) & 0x00ff00ff
    .set                         _e1, (_e1 | (_e1 >> 8)) & 0x0000ffff
    .set                         _o0, ((\lo) >> 1) & 0x55555555
    .set                         _o0, (_o0 | (_o0 >> 1)) & 0x33333333
    .set                         _o0, (_o0 | (_o0 >> 2)) & 0x0f0f0f0f
    .set                         _o0, (_o0 | (_o0 >> 4)) & 0x00ff00ff
    .set                         _o0, (_o0 | (_o0 >> 8)) & 0x0000ffff
    .set                         _o1, ((\hi) >> 1) & 0x55555555
    .set                         _o1, (_o1 | (_o1 >> 1)) & 0x33333333
    .set                         _o1, (_o1 | (_o1 >> 2)) & 0x0f0f0f0f
    .set                         _o1, (_o1 | (_o1 >> 4)) & 0x00ff00ff
    .set                         _o1, (_o1 | (_o1 >> 8)) & 0x0000ffff
    .word                        (_e0 | (_e1 << 16)), (_o0 | (_o1 << 16))
    .endm

    /*                           void KeccakF1600_StatePermute(uint64_t *state) */
KeccakF1600:
KeccakF1600_StatePermute:
    push                         {r4-r11, lr}
    sub                          sp, sp,                                                                           #240
    mov                          r4, r0

    /*                           Step 1 - Convert 25 lanes from (lo, hi) to bit-interleaved (even, odd) */
    movw                         r6,                                                                               #0x5555
    movt                         r6,                                                                               #0x5555
    movw                         r7,                                                                               #0x3333
    movt                         r7,                                                                               #0x3333
    movw                         r8,                                                                               #0x0f0f
    movt                         r8,                                                                               #0x0f0f
    movw                         r9,                                                                               #0x00ff
    movt                         r9,                                                                               #0x00ff
    mov                          r5, r4
    add                          r11, r4,                                                                          #160

.Linterleave_loop:
    /*                           One comparison covers this five-lane block; transforms preserve flags. */
    INTERLEAVE_LANE              1
    .rept                        4
    INTERLEAVE_LANE              0
    .endr
    bne                          .Linterleave_loop

    /*                           Step 2 - 24-Round Keccak-f[1600] Permutation */
    adr                          lr, keccakf1600_round_constants

keccakf1600_round:
    .macro                       KECCAK_ROUND
    /*                           Column parities C[0..4] */
    ldrd                         r0, r1, [r4,                                                                      #0]
    ldrd                         r2, r3, [r4,                                                                      #40]
    ldrd                         r6, r7, [r4,                                                                      #80]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r4,                                                                      #120]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r4,                                                                      #160]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    strd                         r0, r1, [sp,                                                                      #200]

    ldrd                         r0, r1, [r4,                                                                      #8]
    ldrd                         r2, r3, [r4,                                                                      #48]
    ldrd                         r6, r7, [r4,                                                                      #88]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r4,                                                                      #128]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r4,                                                                      #168]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    strd                         r0, r1, [sp,                                                                      #208]

    ldrd                         r0, r1, [r4,                                                                      #16]
    ldrd                         r2, r3, [r4,                                                                      #56]
    ldrd                         r6, r7, [r4,                                                                      #96]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r4,                                                                      #136]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r4,                                                                      #176]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    strd                         r0, r1, [sp,                                                                      #216]

    ldrd                         r0, r1, [r4,                                                                      #24]
    ldrd                         r2, r3, [r4,                                                                      #64]
    ldrd                         r6, r7, [r4,                                                                      #104]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r4,                                                                      #144]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r4,                                                                      #184]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    strd                         r0, r1, [sp,                                                                      #224]

    ldrd                         r0, r1, [r4,                                                                      #32]
    ldrd                         r2, r3, [r4,                                                                      #72]
    ldrd                         r6, r7, [r4,                                                                      #112]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r4,                                                                      #152]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r4,                                                                      #192]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    strd                         r0, r1, [sp,                                                                      #232]

    LOAD_D_INPUTS_BI             4, 1
    THETA_RHO_BI_PAIR_D          0, 0, 0, 5, 16, 36
    THETA_RHO_BI_PAIR            10, 7, 3, 15, 23, 41
    THETA_RHO_BI_PREFETCH        20, 14, 18, 1

    LOAD_D_INPUTS_BI             0, 2
    THETA_RHO_BI_PAIR_PREFETCH_D 6, 10, 1, 1, 44
    THETA_RHO_BI_PAIR            11, 17, 10, 16, 8, 45
    THETA_RHO_BI_PREFETCH        21, 24, 2, 2

    LOAD_D_INPUTS_BI             1, 3
    THETA_RHO_BI_PAIR_PREFETCH_D 7, 20, 62, 11, 6
    THETA_RHO_BI_PAIR            12, 2, 43, 17, 18, 15
    THETA_RHO_BI_PREFETCH        22, 9, 61, 3

    LOAD_D_INPUTS_BI             2, 4
    THETA_RHO_BI_PAIR_PREFETCH_D 8, 5, 28, 21, 55
    THETA_RHO_BI_PAIR            13, 12, 25, 18, 3, 21
    THETA_RHO_BI_PREFETCH        23, 19, 56, 4

    LOAD_D_INPUTS_BI             3, 0
    THETA_RHO_BI_PAIR_PREFETCH_D 9, 15, 27, 6, 20
    THETA_RHO_BI_PAIR            14, 22, 39, 19, 13, 8
    THETA_RHO_BI                 24, 4, 14

    CHI_ROW                      0
    CHI_ROW                      1
    CHI_ROW                      2
    CHI_ROW                      3
    CHI_ROW                      4

    /*                           Iota - XOR bit-interleaved round constant into A[0,0] */
    ldrd                         r0, r1, [r4,                                                                      #0]
    ldrd                         r2, r3, [lr],                                                                     #8
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    strd                         r0, r1, [r4,                                                                      #0]

    .endm

keccakf1600_round:
    KECCAK_ROUND
    tst.w                        lr,                                                                               #0xff
    bne                          keccakf1600_round

    /*                           Step 3 - Convert 25 lanes back from (even, odd) to standard (lo, hi) */
    movw                         r6,                                                                               #0x5555
    movt                         r6,                                                                               #0x5555
    movw                         r7,                                                                               #0x3333
    movt                         r7,                                                                               #0x3333
    movw                         r8,                                                                               #0x0f0f
    movt                         r8,                                                                               #0x0f0f
    movw                         r9,                                                                               #0x00ff
    movt                         r9,                                                                               #0x00ff
    mov                          r5, r4
    add                          r11, r4,                                                                          #160

.Ldeinterleave_loop:
    /*                           Match the five-lane interleave block on the return conversion. */
    DEINTERLEAVE_LANE            1
    .rept                        4
    DEINTERLEAVE_LANE            0
    .endr
    bne                          .Ldeinterleave_loop

    add                          sp, sp,                                                                           #240
    pop                          {r4-r11, pc}

    /*                           Bit-interleaved round constants generated at assembly time */
    .balign                      256
    .space                       64
keccakf1600_round_constants:
    RC64                         0x00000001, 0x00000000
    RC64                         0x00008082, 0x00000000
    RC64                         0x0000808a, 0x80000000
    RC64                         0x80008000, 0x80000000
    RC64                         0x0000808b, 0x00000000
    RC64                         0x80000001, 0x00000000
    RC64                         0x80008081, 0x80000000
    RC64                         0x00008009, 0x80000000
    RC64                         0x0000008a, 0x00000000
    RC64                         0x00000088, 0x00000000
    RC64                         0x80008009, 0x00000000
    RC64                         0x8000000a, 0x00000000
    RC64                         0x8000808b, 0x00000000
    RC64                         0x0000008b, 0x80000000
    RC64                         0x00008089, 0x80000000
    RC64                         0x00008003, 0x80000000
    RC64                         0x00008002, 0x80000000
    RC64                         0x00000080, 0x80000000
    RC64                         0x0000800a, 0x00000000
    RC64                         0x8000000a, 0x80000000
    RC64                         0x80008081, 0x80000000
    RC64                         0x00008080, 0x80000000
    RC64                         0x80000001, 0x00000000
    RC64                         0x80008008, 0x80000000
