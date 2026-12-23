    .syntax                      unified
    .cpu                         cortex-m4
    .thumb

    .global                      KeccakF1600
    .global                      KeccakF1600_StatePermute
    .global                      keccakf1600
    .type                        KeccakF1600, %function
    .type                        KeccakF1600_StatePermute, %function
    .type                        keccakf1600, %function
    .align                       2

    /*
* A lane is stored as two 32-bit words:
    even                         holds bits 0,2,...,62;
    *                            odd holds bits 1,3,...,63. This makes one-bit rotations inexpensive.
    */
    .macro                       RHO_PI_STORE_BI even, odd, target, shift
    .if                          \shift == 0
    strd                         \even, \odd, [sp,                                                                                                             #(\target * 8)]
    .elseif                      \shift == 1
    ror                          r8, \odd,                                                                                                                     #31
    strd                         r8, \even, [sp,                                                                                                               #(\target * 8)]
    .elseif                      \shift == 63
    ror                          r8, \even,                                                                                                                    #1
    strd                         \odd, r8, [sp,                                                                                                                #(\target * 8)]
    .elseif                      ((\shift / 2) * 2) == \shift
    ror                          \even, \even,                                                                                                                 #(32 - (\shift / 2))
    ror                          \odd, \odd,                                                                                                                   #(32 - (\shift / 2))
    strd                         \even, \odd, [sp,                                                                                                             #(\target * 8)]
    .else
    ror                          r8, \odd,                                                                                                                     #(31 - ((\shift - 1) / 2))
    ror                          r9, \even,                                                                                                                    #(32 - ((\shift - 1) / 2))
    strd                         r8, r9, [sp,                                                                                                                  #(\target * 8)]
    .endif
    .endm

    .macro                       THETA_RHO_BI lane, target, shift
    ldrd                         r0, r1, [r12,                                                                                                                 #(\lane * 8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    RHO_PI_STORE_BI              r0, r1, \target, \shift
    .endm

    /*                           C[x] = A[x,0] ^ A[x,1] ^ ... ^ A[x,4]. */
    .macro                       COLUMN_PARITY_PAIR x0, x1, x0_even, x0_odd, x1_even, x1_odd, save_x0, save_x1
    ldrd                         \x0_even, \x0_odd, [r12,                                                                                                      #(\x0 * 8)]
    ldrd                         r2, r3, [r12,                                                                                                                 #((\x0 + 5) * 8)]
    ldrd                         \x1_even, \x1_odd, [r12,                                                                                                      #(\x1 * 8)]
    ldrd                         r8, r9, [r12,                                                                                                                 #((\x1 + 5) * 8)]
    eors                         \x0_even, \x0_even, r2
    eors                         \x0_odd, \x0_odd, r3
    eors                         \x1_even, \x1_even, r8
    eors                         \x1_odd, \x1_odd, r9

    ldrd                         r2, r3, [r12,                                                                                                                 #((\x0 + 10) * 8)]
    ldrd                         r8, r9, [r12,                                                                                                                 #((\x1 + 10) * 8)]
    eors                         \x0_even, \x0_even, r2
    eors                         \x0_odd, \x0_odd, r3
    eors                         \x1_even, \x1_even, r8
    eors                         \x1_odd, \x1_odd, r9

    ldrd                         r2, r3, [r12,                                                                                                                 #((\x0 + 15) * 8)]
    ldrd                         r8, r9, [r12,                                                                                                                 #((\x1 + 15) * 8)]
    eors                         \x0_even, \x0_even, r2
    eors                         \x0_odd, \x0_odd, r3
    eors                         \x1_even, \x1_even, r8
    eors                         \x1_odd, \x1_odd, r9

    ldrd                         r2, r3, [r12,                                                                                                                 #((\x0 + 20) * 8)]
    ldrd                         r8, r9, [r12,                                                                                                                 #((\x1 + 20) * 8)]
    eors                         \x0_even, \x0_even, r2
    eors                         \x0_odd, \x0_odd, r3
    eors                         \x1_even, \x1_even, r8
    eors                         \x1_odd, \x1_odd, r9
    .if                          \save_x0
    strd                         \x0_even, \x0_odd, [sp,                                                                                                       #(200 + (\x0 * 8))]
    .endif
    .if                          \save_x1
    strd                         \x1_even, \x1_odd, [sp,                                                                                                       #(200 + (\x1 * 8))]
    .endif
    .endm

    .macro                       COLUMN_PARITY x
    ldrd                         r0, r1, [r12,                                                                                                                 #(\x * 8)]
    ldrd                         r2, r3, [r12,                                                                                                                 #((\x + 5) * 8)]
    ldrd                         r6, r7, [r12,                                                                                                                 #((\x + 10) * 8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    ldrd                         r2, r3, [r12,                                                                                                                 #((\x + 15) * 8)]
    eors                         r0, r0, r6
    eors                         r1, r1, r7
    ldrd                         r6, r7, [r12,                                                                                                                 #((\x + 20) * 8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r2, r0, r6
    eors                         r3, r1, r7
    strd                         r2, r3, [sp,                                                                                                                  #(200 + (\x * 8))]
    .endm

    .macro                       LOAD_D_INPUTS_BI prev, next
    ldrd                         r2, r3, [sp,                                                                                                                  #(200 + (\prev * 8))]
    ldrd                         r8, r9, [sp,                                                                                                                  #(200 + (\next * 8))]
    .endm

    .macro                       THETA_RHO_BI_PAIR lane0, target0, shift0, lane1, target1, shift1
    ldrd                         r0, r1, [r12,                                                                                                                 #(\lane0 * 8)]
    ldrd                         r6, r7, [r12,                                                                                                                 #(\lane1 * 8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r6, r6, r2
    eors                         r7, r7, r3
    RHO_PI_STORE_BI              r0, r1, \target0, \shift0
    RHO_PI_STORE_BI              r6, r7, \target1, \shift1
    .endm

    .macro                       THETA_RHO_BI_PAIR_D lane0, target0, shift0, lane1, target1, shift1, next_even, next_odd
    ldrd                         r0, r1, [r12,                                                                                                                 #(\lane0 * 8)]
    ldrd                         r6, r7, [r12,                                                                                                                 #(\lane1 * 8)]
    eors                         r2, r2, \next_odd, ror                                                                                                        #31
    eors                         r3, r3, \next_even
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    eors                         r6, r6, r2
    eors                         r7, r7, r3
    RHO_PI_STORE_BI              r0, r1, \target0, \shift0
    RHO_PI_STORE_BI              r6, r7, \target1, \shift1
    .endm

    .macro                       THETA_RHO_BI_PAIR_PREFETCH_D lane1, target0, shift0, target1, shift1, prev_even, prev_odd, d_even, d_odd, next_even, next_odd
    ldrd                         r0, r1, [r12,                                                                                                                 #(\lane1 * 8)]
    eors                         \d_even, \prev_even, \next_odd, ror                                                                                           #31
    eors                         \d_odd, \prev_odd, \next_even
    eors                         r6, r6, \d_even
    eors                         r7, r7, \d_odd
    eors                         r0, r0, \d_even
    eors                         r1, r1, \d_odd
    RHO_PI_STORE_BI              r6, r7, \target0, \shift0
    RHO_PI_STORE_BI              r0, r1, \target1, \shift1
    .endm

    .macro                       THETA_RHO_BI_PREFETCH lane, target, shift, next_lane
    ldrd                         r0, r1, [r12,                                                                                                                 #(\lane * 8)]
    ldrd                         r6, r7, [r12,                                                                                                                 #(\next_lane * 8)]
    eors                         r0, r0, r2
    eors                         r1, r1, r3
    RHO_PI_STORE_BI              r0, r1, \target, \shift
    .endm

    .macro                       CHI_ROW row
    ldmia.w                      sp!, {r0-r3, r6-r11}

    bics                         r4, r8, r6
    eors                         r4, r4, r2
    bics                         r5, r9, r7
    eors                         r5, r5, r3
    strd                         r4, r5, [r12,                                                                                                                 #(\row * 40 + 8)]

    bics                         r4, r10, r8
    eors                         r4, r4, r6
    bics                         r5, r11, r9
    eors                         r5, r5, r7
    strd                         r4, r5, [r12,                                                                                                                 #(\row * 40 + 16)]

    bics                         r4, r0, r10
    eors                         r4, r4, r8
    bics                         r5, r1, r11
    eors                         r5, r5, r9
    strd                         r4, r5, [r12,                                                                                                                 #(\row * 40 + 24)]

    /*                           B3 is dead after lane 3, so Iota can use its registers. */
    .if                          \row == 0
    ldrd                         r8, r9, [lr],                                                                                                                 #8
    .endif

    /*                           Lane 0 can overwrite B2 after lanes 1-3 are complete. */
    bics                         r6, r2
    eors                         r6, r0
    bics                         r7, r3
    eors                         r7, r1
    .if                          \row == 0
    eors                         r6, r8
    eors                         r7, r9
    .endif
    strd                         r6, r7, [r12,                                                                                                                 #(\row * 40)]

    /*                           Lane 4 can overwrite B1 now that lane 0 is complete. */
    bics                         r2, r0
    eors                         r2, r10
    bics                         r3, r1
    eors                         r3, r11
    strd                         r2, r3, [r12,                                                                                                                 #(\row * 40 + 32)]
    .endm

    /*                           Convert the standard (lo, hi) lane at r5 into interleaved words. */
    .macro                       INTERLEAVE_LANE check
    ldrd                         r0, r1, [r5]
    .if                          \check
    cmp                          r5, r11
    .endif
    and                          r2, r0, r6
    and                          r3, r1, r6
    and                          r0, r6, r0, lsr                                                                                                               #1
    and                          r1, r6, r1, lsr                                                                                                               #1

    orr                          r2, r2, r2, lsr                                                                                                               #1
    orr                          r3, r3, r3, lsr                                                                                                               #1
    orr                          r0, r0, r0, lsr                                                                                                               #1
    orr                          r1, r1, r1, lsr                                                                                                               #1
    and                          r2, r2, r7
    and                          r3, r3, r7
    and                          r0, r0, r7
    and                          r1, r1, r7

    orr                          r2, r2, r2, lsr                                                                                                               #2
    orr                          r3, r3, r3, lsr                                                                                                               #2
    orr                          r0, r0, r0, lsr                                                                                                               #2
    orr                          r1, r1, r1, lsr                                                                                                               #2
    and                          r2, r2, r8
    and                          r3, r3, r8
    and                          r0, r0, r8
    and                          r1, r1, r8

    orr                          r2, r2, r2, lsr                                                                                                               #4
    orr                          r3, r3, r3, lsr                                                                                                               #4
    orr                          r0, r0, r0, lsr                                                                                                               #4
    orr                          r1, r1, r1, lsr                                                                                                               #4
    and                          r2, r2, r9
    and                          r3, r3, r9
    and                          r0, r0, r9
    and                          r1, r1, r9

    orr                          r2, r2, r2, lsr                                                                                                               #8
    orr                          r3, r3, r3, lsr                                                                                                               #8
    orr                          r0, r0, r0, lsr                                                                                                               #8
    orr                          r1, r1, r1, lsr                                                                                                               #8
    bfi                          r2, r3,                                                                                                                       #16, #16
    bfi                          r0, r1,                                                                                                                       #16, #16
    strd                         r2, r0, [r5],                                                                                                                 #8
    .endm

    /*                           Convert the interleaved lane at r5 back into standard (lo, hi) words. */
    .macro                       DEINTERLEAVE_LANE check
    ldrd                         r2, r0, [r5]
    .if                          \check
    cmp                          r5, r11
    .endif
    lsr                          r3, r2,                                                                                                                       #16
    lsr                          r1, r0,                                                                                                                       #16
    uxth                         r2, r2
    uxth                         r0, r0

    orr                          r2, r2, r2, lsl                                                                                                               #8
    orr                          r3, r3, r3, lsl                                                                                                               #8
    orr                          r0, r0, r0, lsl                                                                                                               #8
    orr                          r1, r1, r1, lsl                                                                                                               #8
    and                          r2, r2, r9
    and                          r3, r3, r9
    and                          r0, r0, r9
    and                          r1, r1, r9

    orr                          r2, r2, r2, lsl                                                                                                               #4
    orr                          r3, r3, r3, lsl                                                                                                               #4
    orr                          r0, r0, r0, lsl                                                                                                               #4
    orr                          r1, r1, r1, lsl                                                                                                               #4
    and                          r2, r2, r8
    and                          r3, r3, r8
    and                          r0, r0, r8
    and                          r1, r1, r8

    orr                          r2, r2, r2, lsl                                                                                                               #2
    orr                          r3, r3, r3, lsl                                                                                                               #2
    orr                          r0, r0, r0, lsl                                                                                                               #2
    orr                          r1, r1, r1, lsl                                                                                                               #2
    and                          r2, r2, r7
    and                          r3, r3, r7
    and                          r0, r0, r7
    and                          r1, r1, r7

    orr                          r2, r2, r2, lsl                                                                                                               #1
    orr                          r3, r3, r3, lsl                                                                                                               #1
    orr                          r0, r0, r0, lsl                                                                                                               #1
    orr                          r1, r1, r1, lsl                                                                                                               #1
    and                          r2, r2, r6
    and                          r3, r3, r6
    and                          r0, r0, r6
    and                          r1, r1, r6
    orr                          r0, r2, r0, lsl                                                                                                               #1
    orr                          r1, r3, r1, lsl                                                                                                               #1
    strd                         r0, r1, [r5],                                                                                                                 #8
    .endm

    /*                           Spread each half-word's bits into even bit positions at assembly time. */
    .macro                       SPREAD16 value
    .set                         \value, (\value) & 0x55555555
    .set                         \value, (\value | (\value >> 1)) & 0x33333333
    .set                         \value, (\value | (\value >> 2)) & 0x0f0f0f0f
    .set                         \value, (\value | (\value >> 4)) & 0x00ff00ff
    .set                         \value, (\value | (\value >> 8)) & 0x0000ffff
    .endm

    .macro                       RC64 low, high
    .set                         even_low, (\low)
    .set                         even_high, (\high)
    .set                         odd_low, ((\low) >> 1)
    .set                         odd_high, ((\high) >> 1)
    SPREAD16                     even_low
    SPREAD16                     even_high
    SPREAD16                     odd_low
    SPREAD16                     odd_high
    .word                        (even_low | (even_high << 16)), (odd_low | (odd_high << 16))
    .endm

KeccakF1600:
KeccakF1600_StatePermute:
keccakf1600:
    push                         {r4-r11, lr}
    sub                          sp, sp,                                                                                                                       #240
    mov                          r12, r0

    /*                           Bit-interleave all 25 lanes once, then keep the working state that way. */
    movw                         r6,                                                                                                                           #0x5555
    movt                         r6,                                                                                                                           #0x5555
    movw                         r7,                                                                                                                           #0x3333
    movt                         r7,                                                                                                                           #0x3333
    movw                         r8,                                                                                                                           #0x0f0f
    movt                         r8,                                                                                                                           #0x0f0f
    movw                         r9,                                                                                                                           #0x00ff
    movt                         r9,                                                                                                                           #0x00ff
    mov                          r5, r12
    movs                         r4,                                                                                                                           #5
.Linterleave:
    INTERLEAVE_LANE              0
    .rept                        4
    INTERLEAVE_LANE              0
    .endr
    subs                         r4, r4,                                                                                                                       #1
    bne                          .Linterleave

    adr                          lr, .Lround_constants
.Lround:
    COLUMN_PARITY_PAIR           0, 1, r4, r5, r10, r11, 0, 0
    COLUMN_PARITY_PAIR           2, 3, r0, r1, r6, r7, 1, 1
    COLUMN_PARITY                4

    /*                           Keep C0, C1, and C4 in registers when they are needed again. */
    THETA_RHO_BI_PAIR_D          0, 0, 0, 5, 16, 36, r10, r11
    THETA_RHO_BI_PAIR            10, 7, 3, 15, 23, 41
    THETA_RHO_BI_PREFETCH        20, 14, 18, 1

    ldrd                         r8, r9, [sp,                                                                                                                  #216]
    THETA_RHO_BI_PAIR_PREFETCH_D 6, 10, 1, 1, 44, r4, r5, r2, r3, r8, r9
    THETA_RHO_BI_PAIR            11, 17, 10, 16, 8, 45
    THETA_RHO_BI_PREFETCH        21, 24, 2, 2

    /*                           C1 stays in r10/r11 for D2; only C3 needs to be loaded. */
    ldrd                         r8, r9, [sp,                                                                                                                  #224]
    THETA_RHO_BI_PAIR_PREFETCH_D 7, 20, 62, 11, 6, r10, r11, r2, r3, r8, r9
    THETA_RHO_BI_PAIR            12, 2, 43, 17, 18, 15
    THETA_RHO_BI_PREFETCH        22, 9, 61, 3

    LOAD_D_INPUTS_BI             2, 4
    THETA_RHO_BI_PAIR_PREFETCH_D 8, 5, 28, 21, 55, r2, r3, r2, r3, r8, r9
    THETA_RHO_BI_PAIR            13, 12, 25, 18, 3, 21
    THETA_RHO_BI_PREFETCH        23, 19, 56, 4

    ldrd                         r2, r3, [sp,                                                                                                                  #224]
    THETA_RHO_BI_PAIR_PREFETCH_D 9, 15, 27, 6, 20, r2, r3, r2, r3, r4, r5
    THETA_RHO_BI_PAIR            14, 22, 39, 19, 13, 8
    THETA_RHO_BI                 24, 4, 14

    /*                           Each Chi row consumes 40 stack bytes; restore the scratch base afterward. */
    CHI_ROW                      0
    CHI_ROW                      1
    CHI_ROW                      2
    CHI_ROW                      3
    CHI_ROW                      4
    sub                          sp, sp,                                                                                                                       #200

    tst.w                        lr,                                                                                                                           #0xff
    bne                          .Lround

    /*                           Restore the conventional 64-bit lane representation for the C caller. */
    movw                         r6,                                                                                                                           #0x5555
    movt                         r6,                                                                                                                           #0x5555
    movw                         r7,                                                                                                                           #0x3333
    movt                         r7,                                                                                                                           #0x3333
    movw                         r8,                                                                                                                           #0x0f0f
    movt                         r8,                                                                                                                           #0x0f0f
    movw                         r9,                                                                                                                           #0x00ff
    movt                         r9,                                                                                                                           #0x00ff
    mov                          r5, r12
    movs                         r4,                                                                                                                           #5
.Ldeinterleave:
    DEINTERLEAVE_LANE            0
    .rept                        4
    DEINTERLEAVE_LANE            0
    .endr
    subs                         r4, r4,                                                                                                                       #1
    bne                          .Ldeinterleave

    add                          sp, sp,                                                                                                                       #240
    pop                          {r4-r11, pc}
    .size                        KeccakF1600, .-KeccakF1600
    .size                        KeccakF1600_StatePermute, .-KeccakF1600_StatePermute
    .size                        keccakf1600, .-keccakf1600

    /*
    *                            The table begins 64 bytes into a 256-byte block. After 24 constants,
    *                            lr points at the next block, so one TST ends the fixed-round loop.
    */
    .balign                      256
    .space                       64
.Lround_constants:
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
