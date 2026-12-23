    .syntax    unified
    .cpu       cortex-m4
    .thumb

    .global    KeccakF1600
    .global    KeccakF1600_StatePermute
    .global    shake256_absorb
    .global    shake256_squeezeblocks
    .global    shake256
    .type      KeccakF1600, %function
    .type      KeccakF1600_StatePermute, %function
    .type      shake256_absorb, %function
    .type      shake256_squeezeblocks, %function
    .type      shake256, %function

    .align     2

    /*
    *          Rotate a 64-bit value held as little-endian (lo, hi) register pairs.
    *          The macro only clobbers the two explicitly supplied scratch registers.
    */
    .macro     ROL64 lo, hi, shift, tmp0, tmp1
    .if        \shift == 0
    .elseif    \shift == 32
    mov        \tmp0, \lo
    mov        \lo, \hi
    mov        \hi, \tmp0
    .elseif    \shift < 32
    mov        \tmp0, \lo
    lsls       \lo, \lo,                                                                    #\shift
    lsrs       \tmp1, \hi,                                                                  #(32-\shift)
    orrs       \lo, \lo, \tmp1
    lsls       \hi, \hi,                                                                    #\shift
    lsrs       \tmp1, \tmp0,                                                                #(32-\shift)
    orrs       \hi, \hi, \tmp1
    .else
    mov        \tmp0, \hi
    mov        \hi, \lo
    mov        \lo, \tmp0
    lsls       \lo, \lo,                                                                    #(\shift-32)
    lsrs       \tmp1, \hi,                                                                  #(64-\shift)
    orrs       \lo, \lo, \tmp1
    lsls       \hi, \hi,                                                                    #(\shift-32)
    lsrs       \tmp1, \tmp0,                                                                #(64-\shift)
    orrs       \hi, \hi, \tmp1
    .endif
    .endm

    /*         A[x,y] ^= D[x]. */
    .macro     THETA_LANE lane, dhi, dlo
    ldrd       r0, r1, [r4,                                                                 #(\lane*8)]
    eors       r0, r0, \dlo
    eors       r1, r1, \dhi
    strd       r0, r1, [r4,                                                                 #(\lane*8)]
    .endm

    /*         D[x] = C[x-1] ^ ROT(C[x+1], 1). */
    .macro     COMPUTE_D column, prev, next
    ldrd       r2, r3, [r6,                                                                 #(\prev*8)]
    ldrd       r8, r9, [r6,                                                                 #(\next*8)]
    ROL64      r8, r9, 1, r10, r11
    eors       r2, r2, r8
    eors       r3, r3, r9
    .endm

    /*         B[y, 2*x+3*y] = ROT(A[x,y], rho[x,y]). */
    .macro     RHO_PI lane, target, shift
    ldrd       r0, r1, [r4,                                                                 #(\lane*8)]
    ROL64      r0, r1, \shift, r2, r3
    strd       r0, r1, [r5,                                                                 #(\target*8)]
    .endm

    /*         A[x,y] = B[x,y] ^ ((~B[x+1,y]) & B[x+2,y]). */
    .macro     CHI lane0, lane1, lane2
    ldrd       r0, r1, [r5,                                                                 #(\lane0*8)]
    ldrd       r2, r3, [r5,                                                                 #(\lane1*8)]
    ldrd       r8, r9, [r5,                                                                 #(\lane2*8)]
    bics       r8, r8, r2
    bics       r9, r9, r3
    eors       r0, r0, r8
    eors       r1, r1, r9
    strd       r0, r1, [r4,                                                                 #(\lane0*8)]
    .endm

    /*         ========================================================================= */
    /*         void KeccakF1600_StatePermute(uint64_t *state); */
    /*         ========================================================================= */
KeccakF1600:
KeccakF1600_StatePermute:
    push       {r4-r11, lr}
    sub        sp, sp,                                                                      #240
    mov        r4, r0
    mov        r5, sp
    add        r6, sp,                                                                      #200
    adr        r7, keccakf1600_round_constants
    movs       r12,                                                                         #24

keccakf1600_round:
    /*         C[x] = A[x,0] ^ A[x,1] ^ ... ^ A[x,4]. */
    ldr        r0, [r4,                                                                     #0]
    ldr        r1, [r4,                                                                     #4]
    ldr        r2, [r4,                                                                     #40]
    ldr        r3, [r4,                                                                     #44]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #80]
    ldr        r3, [r4,                                                                     #84]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #120]
    ldr        r3, [r4,                                                                     #124]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #160]
    ldr        r3, [r4,                                                                     #164]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r6,                                                                     #0]
    str        r1, [r6,                                                                     #4]

    ldr        r0, [r4,                                                                     #8]
    ldr        r1, [r4,                                                                     #12]
    ldr        r2, [r4,                                                                     #48]
    ldr        r3, [r4,                                                                     #52]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #88]
    ldr        r3, [r4,                                                                     #92]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #128]
    ldr        r3, [r4,                                                                     #132]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #168]
    ldr        r3, [r4,                                                                     #172]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r6,                                                                     #8]
    str        r1, [r6,                                                                     #12]

    ldr        r0, [r4,                                                                     #16]
    ldr        r1, [r4,                                                                     #20]
    ldr        r2, [r4,                                                                     #56]
    ldr        r3, [r4,                                                                     #60]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #96]
    ldr        r3, [r4,                                                                     #100]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #136]
    ldr        r3, [r4,                                                                     #140]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #176]
    ldr        r3, [r4,                                                                     #180]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r6,                                                                     #16]
    str        r1, [r6,                                                                     #20]

    ldr        r0, [r4,                                                                     #24]
    ldr        r1, [r4,                                                                     #28]
    ldr        r2, [r4,                                                                     #64]
    ldr        r3, [r4,                                                                     #68]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #104]
    ldr        r3, [r4,                                                                     #108]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #144]
    ldr        r3, [r4,                                                                     #148]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #184]
    ldr        r3, [r4,                                                                     #188]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r6,                                                                     #24]
    str        r1, [r6,                                                                     #28]

    ldr        r0, [r4,                                                                     #32]
    ldr        r1, [r4,                                                                     #36]
    ldr        r2, [r4,                                                                     #72]
    ldr        r3, [r4,                                                                     #76]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #112]
    ldr        r3, [r4,                                                                     #116]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #152]
    ldr        r3, [r4,                                                                     #156]
    eors       r0, r0, r2
    eors       r1, r1, r3
    ldr        r2, [r4,                                                                     #192]
    ldr        r3, [r4,                                                                     #196]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r6,                                                                     #32]
    str        r1, [r6,                                                                     #36]

    COMPUTE_D  0, 4, 1
    THETA_LANE 0, r3, r2
    THETA_LANE 5, r3, r2
    THETA_LANE 10, r3, r2
    THETA_LANE 15, r3, r2
    THETA_LANE 20, r3, r2

    COMPUTE_D  1, 0, 2
    THETA_LANE 1, r3, r2
    THETA_LANE 6, r3, r2
    THETA_LANE 11, r3, r2
    THETA_LANE 16, r3, r2
    THETA_LANE 21, r3, r2

    COMPUTE_D  2, 1, 3
    THETA_LANE 2, r3, r2
    THETA_LANE 7, r3, r2
    THETA_LANE 12, r3, r2
    THETA_LANE 17, r3, r2
    THETA_LANE 22, r3, r2

    COMPUTE_D  3, 2, 4
    THETA_LANE 3, r3, r2
    THETA_LANE 8, r3, r2
    THETA_LANE 13, r3, r2
    THETA_LANE 18, r3, r2
    THETA_LANE 23, r3, r2

    COMPUTE_D  4, 3, 0
    THETA_LANE 4, r3, r2
    THETA_LANE 9, r3, r2
    THETA_LANE 14, r3, r2
    THETA_LANE 19, r3, r2
    THETA_LANE 24, r3, r2

    RHO_PI     0, 0, 0
    RHO_PI     5, 16, 36
    RHO_PI     10, 7, 3
    RHO_PI     15, 23, 41
    RHO_PI     20, 14, 18
    RHO_PI     1, 10, 1
    RHO_PI     6, 1, 44
    RHO_PI     11, 17, 10
    RHO_PI     16, 8, 45
    RHO_PI     21, 24, 2
    RHO_PI     2, 20, 62
    RHO_PI     7, 11, 6
    RHO_PI     12, 2, 43
    RHO_PI     17, 18, 15
    RHO_PI     22, 9, 61
    RHO_PI     3, 5, 28
    RHO_PI     8, 21, 55
    RHO_PI     13, 12, 25
    RHO_PI     18, 3, 21
    RHO_PI     23, 19, 56
    RHO_PI     4, 15, 27
    RHO_PI     9, 6, 20
    RHO_PI     14, 22, 39
    RHO_PI     19, 13, 8
    RHO_PI     24, 4, 14

    CHI        0, 1, 2
    CHI        1, 2, 3
    CHI        2, 3, 4
    CHI        3, 4, 0
    CHI        4, 0, 1
    CHI        5, 6, 7
    CHI        6, 7, 8
    CHI        7, 8, 9
    CHI        8, 9, 5
    CHI        9, 5, 6
    CHI        10, 11, 12
    CHI        11, 12, 13
    CHI        12, 13, 14
    CHI        13, 14, 10
    CHI        14, 10, 11
    CHI        15, 16, 17
    CHI        16, 17, 18
    CHI        17, 18, 19
    CHI        18, 19, 15
    CHI        19, 15, 16
    CHI        20, 21, 22
    CHI        21, 22, 23
    CHI        22, 23, 24
    CHI        23, 24, 20
    CHI        24, 20, 21

    ldr        r0, [r4,                                                                     #0]
    ldr        r1, [r4,                                                                     #4]
    ldr        r2, [r7]
    ldr        r3, [r7,                                                                     #4]
    eors       r0, r0, r2
    eors       r1, r1, r3
    str        r0, [r4,                                                                     #0]
    str        r1, [r4,                                                                     #4]
    add        r7, r7,                                                                      #8
    subs       r12, r12,                                                                    #1
    bne        keccakf1600_round

    add        sp, sp,                                                                      #240
    pop        {r4-r11, pc}

    .align     2

shake256_absorb:
    push       {r4-r11, lr}
    sub        sp, sp,                                                                      #200
    mov        r4, r0
    mov        r5, r1
    mov        r6, r2

    /* Zero the state. */
    movs       r7,                                                                         #25
    movs       r8,                                                                         #0
.Lab_zero_state:
    strd       r8, r8, [r4],                                                                #8
    subs       r7, r7,                                                                      #1
    bne        .Lab_zero_state
    sub        r4, r4,                                                                      #200

    movs       r7,                                                                         #136
.Lab_absorb_full:
    cmp        r6, r7
    blo        .Lab_absorb_pad

.Lab_absorb_lanes:
    mov        r8, r4
    mov        r9, r5
    movs       r10,                                                                        #17
.Lab_absorb_lane:
    ldrd       r11, r12, [r9],                                                             #8
    ldrd       r0, r1, [r8]
    eors       r0, r0, r11
    eors       r1, r1, r12
    strd       r0, r1, [r8],                                                               #8
    subs       r10, r10,                                                                   #1
    bne        .Lab_absorb_lane

    mov        r0, r4
    bl         KeccakF1600
    add        r5, r5,                                                                     #136
    sub        r6, r6,                                                                     #136
    b          .Lab_absorb_full

.Lab_absorb_pad:
    mov        r8, sp
    movs       r9,                                                                         #25
    movs       r10,                                                                        #0
.Lab_clear_pad:
    strd       r10, r10, [r8],                                                             #8
    subs       r9, r9,                                                                      #1
    bne        .Lab_clear_pad

    movs       r8,                                                                         #0
.Lab_copy_pad:
    cmp        r8, r6
    bhs        .Lab_finish_pad
    ldrb       r9, [r5, r8]
    strb       r9, [sp, r8]
    add        r8, r8,                                                                     #1
    b          .Lab_copy_pad

.Lab_finish_pad:
    movs       r9,                                                                         #31
    strb       r9, [sp, r8]
    movs       r9,                                                                         #135
    ldrb       r10, [sp, r9]
    orrs       r10, r10,                                                                   #128
    strb       r10, [sp, r9]

    mov        r8, sp
    mov        r9, r4
    movs       r10,                                                                        #17
.Lab_xor_pad:
    ldrd       r11, r12, [r8],                                                             #8
    ldrd       r0, r1, [r9]
    eors       r0, r0, r11
    eors       r1, r1, r12
    strd       r0, r1, [r9],                                                               #8
    subs       r10, r10,                                                                   #1
    bne        .Lab_xor_pad

    add        sp, sp,                                                                      #200
    pop        {r4-r11, pc}

shake256_squeezeblocks:
    push       {r4-r8, lr}
    mov        r4, r0
    mov        r5, r1
    mov        r6, r2

.Lab_squeeze_block:
    cmp        r5,                                                                         #0
    beq        .Lab_squeeze_done
    mov        r0, r6
    bl         KeccakF1600

    mov        r7, r4
    mov        r8, r6
    movs       r9,                                                                         #17
.Lab_store_block:
    ldrd       r0, r1, [r8],                                                               #8
    strd       r0, r1, [r7],                                                               #8
    subs       r9, r9,                                                                     #1
    bne        .Lab_store_block

    add        r4, r4,                                                                     #136
    subs       r5, r5,                                                                     #1
    b          .Lab_squeeze_block

.Lab_squeeze_done:
    pop        {r4-r8, pc}

shake256:
    push       {r4-r8, lr}
    sub        sp, sp,                                                                      #336

    mov        r4, r0
    mov        r5, r1
    mov        r6, r2
    mov        r7, r3

    mov        r0, sp
    mov        r1, r6
    mov        r2, r7
    bl         shake256_absorb

    mov        r8,                                                                         #136
    udiv       r1, r5, r8
    mov        r0, r4
    mov        r2, sp
    bl         shake256_squeezeblocks

    mov        r8,                                                                         #136
    udiv       r9, r5, r8
    mul        r9, r9, r8
    sub        r5, r5, r9
    add        r4, r4, r9

    cmp        r5,                                                                         #0
    beq        .Lab_shake_done

    add        r0, sp,                                                                     #200
    movs       r1,                                                                         #1
    mov        r2, sp
    bl         shake256_squeezeblocks

    movs       r8,                                                                         #0
.Lab_copy_remainder:
    cmp        r8, r5
    bhs        .Lab_shake_done
    ldrb       r9, [sp, #200]
    add        r10, sp,                                                                    #200
    ldrb       r9, [r10, r8]
    strb       r9, [r4, r8]
    add        r8, r8,                                                                     #1
    b          .Lab_copy_remainder

.Lab_shake_done:
    add        sp, sp,                                                                      #336
    pop        {r4-r8, pc}

    .align     2
keccakf1600_round_constants:
    .word      0x00000001, 0x00000000
    .word      0x00008082, 0x00000000
    .word      0x0000808a, 0x80000000
    .word      0x80008000, 0x80000000
    .word      0x0000808b, 0x00000000
    .word      0x80000001, 0x00000000
    .word      0x80008081, 0x80000000
    .word      0x00008009, 0x80000000
    .word      0x0000008a, 0x00000000
    .word      0x00000088, 0x00000000
    .word      0x80008009, 0x00000000
    .word      0x8000000a, 0x00000000
    .word      0x8000808b, 0x00000000
    .word      0x0000008b, 0x80000000
    .word      0x00008089, 0x80000000
    .word      0x00008003, 0x80000000
    .word      0x00008002, 0x80000000
    .word      0x00000080, 0x80000000
    .word      0x0000800a, 0x00000000
    .word      0x8000000a, 0x80000000
    .word      0x80008081, 0x80000000
    .word      0x00008080, 0x80000000
    .word      0x80000001, 0x00000000
    .word      0x80008008, 0x80000000
