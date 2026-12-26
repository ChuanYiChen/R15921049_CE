    .syntax   unified
    .cpu      cortex-m4
    .thumb

    .global   KeccakF1600
    .global   KeccakF1600_StatePermute
    .type     KeccakF1600, %function
    .type     KeccakF1600_StatePermute, %function

    .align    2

    //Rotate  a 64-bit value
    .macro    ROL64 lo, hi, shift, tmp0, tmp1
    .if       \shift == 0
    .elseif   \shift == 1
    movs      r6,                                       #0
    lsls      \lo, \lo,                                 #1
    adcs      \hi, \hi, \hi
    adc       \lo, \lo, r6
    .elseif   \shift == 32
    mov       \tmp0, \lo
    mov       \lo, \hi
    mov       \hi, \tmp0
    .elseif   \shift < 32
    mov       \tmp0, \lo
    lsls      \lo, \lo,                                 #\shift
    orrs      \lo, \lo, \hi, lsr                        #(32-\shift)
    lsls      \hi, \hi,                                 #\shift
    orrs      \hi, \hi, \tmp0, lsr                      #(32-\shift)
    .else
    mov       \tmp0, \lo
    mov       \tmp1, \hi
    lsls      \lo, \tmp1,                               #(\shift-32)
    orrs      \lo, \lo, \tmp0, lsr                      #(64-\shift)
    lsls      \hi, \tmp0,                               #(\shift-32)
    orrs      \hi, \hi, \tmp1, lsr                      #(64-\shift)
    .endif
    .endm

    //        D[x] = C[x-1] ^ ROT(C[x+1], 1).
    .macro    COMPUTE_D column, prev, next
    ldrd      r2, r3, [sp,                              #(200+\prev*8)]
    ldrd      r8, r9, [sp,                              #(200+\next*8)]
    eors      r2, r2, r8, lsl                           #1
    eors      r2, r2, r9, lsr                           #31
    eors      r3, r3, r9, lsl                           #1
    eors      r3, r3, r8, lsr                           #31
    .endm

    //        Theta, Rho, and Pi
    .macro    THETA_RHO lane, target, shift
    ldrd      r0, r1, [r4,                              #(\lane*8)]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ROL64     r0, r1, \shift, r8, r9
    strd      r0, r1, [sp,                              #(\target*8)]
    .endm

    //Chi
    .macro    CHI_ROW row
    .if       \row == 0
    mov       r5, sp
    .else
    add.w     r5, sp,                                   #(\row*40)
    .endif
    ldmia.w   r5, {r0-r3, r6-r11}
    bics      r12, r6, r2
    eors      r12, r12, r0
    bics      r5, r7, r3
    eors      r5, r5, r1
    strd      r12, r5, [r4,                             #(\row*40)]
    bics      r12, r8, r6
    eors      r12, r12, r2
    bics      r5, r9, r7
    eors      r5, r5, r3
    strd      r12, r5, [r4,                             #(\row*40+8)]
    bics      r12, r10, r8
    eors      r12, r12, r6
    bics      r5, r11, r9
    eors      r5, r5, r7
    strd      r12, r5, [r4,                             #(\row*40+16)]
    bics      r12, r0, r10
    eors      r12, r12, r8
    bics      r5, r1, r11
    eors      r5, r5, r9
    strd      r12, r5, [r4,                             #(\row*40+24)]
    bics      r12, r2, r0
    eors      r12, r12, r10
    bics      r5, r3, r1
    eors      r5, r5, r11
    strd      r12, r5, [r4,                             #(\row*40+32)]
    .endm

    //void    KeccakF1600_StatePermute(uint64_t *state)
KeccakF1600:
KeccakF1600_StatePermute:
    push      {r4-r11, lr}
    sub       sp, sp,                                   #240
    mov       r4, r0
    adr       lr, keccakf1600_round_constants

keccakf1600_round:
    //C[x]    = A[x,0] ^ A[x,1] ^ ... ^ A[x,4]
    ldrd      r0, r1, [r4,                              #0]
    ldrd      r2, r3, [r4,                              #40]
    ldrd      r6, r7, [r4,                              #80]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ldrd      r2, r3, [r4,                              #120]
    eors      r0, r0, r6
    eors      r1, r1, r7
    ldrd      r6, r7, [r4,                              #160]
    eors      r0, r0, r2
    eors      r1, r1, r3
    eors      r0, r0, r6
    eors      r1, r1, r7
    strd      r0, r1, [sp,                              #200]

    ldrd      r0, r1, [r4,                              #8]
    ldrd      r2, r3, [r4,                              #48]
    ldrd      r6, r7, [r4,                              #88]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ldrd      r2, r3, [r4,                              #128]
    eors      r0, r0, r6
    eors      r1, r1, r7
    ldrd      r6, r7, [r4,                              #168]
    eors      r0, r0, r2
    eors      r1, r1, r3
    eors      r0, r0, r6
    eors      r1, r1, r7
    strd      r0, r1, [sp,                              #208]

    ldrd      r0, r1, [r4,                              #16]
    ldrd      r2, r3, [r4,                              #56]
    ldrd      r6, r7, [r4,                              #96]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ldrd      r2, r3, [r4,                              #136]
    eors      r0, r0, r6
    eors      r1, r1, r7
    ldrd      r6, r7, [r4,                              #176]
    eors      r0, r0, r2
    eors      r1, r1, r3
    eors      r0, r0, r6
    eors      r1, r1, r7
    strd      r0, r1, [sp,                              #216]

    ldrd      r0, r1, [r4,                              #24]
    ldrd      r2, r3, [r4,                              #64]
    ldrd      r6, r7, [r4,                              #104]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ldrd      r2, r3, [r4,                              #144]
    eors      r0, r0, r6
    eors      r1, r1, r7
    ldrd      r6, r7, [r4,                              #184]
    eors      r0, r0, r2
    eors      r1, r1, r3
    eors      r0, r0, r6
    eors      r1, r1, r7
    strd      r0, r1, [sp,                              #224]

    ldrd      r0, r1, [r4,                              #32]
    ldrd      r2, r3, [r4,                              #72]
    ldrd      r6, r7, [r4,                              #112]
    eors      r0, r0, r2
    eors      r1, r1, r3
    ldrd      r2, r3, [r4,                              #152]
    eors      r0, r0, r6
    eors      r1, r1, r7
    ldrd      r6, r7, [r4,                              #192]
    eors      r0, r0, r2
    eors      r1, r1, r3
    eors      r0, r0, r6
    eors      r1, r1, r7
    strd      r0, r1, [sp,                              #232]

    COMPUTE_D 0, 4, 1
    THETA_RHO 0, 0, 0
    THETA_RHO 5, 16, 36
    THETA_RHO 10, 7, 3
    THETA_RHO 15, 23, 41
    THETA_RHO 20, 14, 18

    COMPUTE_D 1, 0, 2
    THETA_RHO 1, 10, 1
    THETA_RHO 6, 1, 44
    THETA_RHO 11, 17, 10
    THETA_RHO 16, 8, 45
    THETA_RHO 21, 24, 2

    COMPUTE_D 2, 1, 3
    THETA_RHO 2, 20, 62
    THETA_RHO 7, 11, 6
    THETA_RHO 12, 2, 43
    THETA_RHO 17, 18, 15
    THETA_RHO 22, 9, 61

    COMPUTE_D 3, 2, 4
    THETA_RHO 3, 5, 28
    THETA_RHO 8, 21, 55
    THETA_RHO 13, 12, 25
    THETA_RHO 18, 3, 21
    THETA_RHO 23, 19, 56

    COMPUTE_D 4, 3, 0
    THETA_RHO 4, 15, 27
    THETA_RHO 9, 6, 20
    THETA_RHO 14, 22, 39
    THETA_RHO 19, 13, 8
    THETA_RHO 24, 4, 14

    CHI_ROW   0
    CHI_ROW   1
    CHI_ROW   2
    CHI_ROW   3
    CHI_ROW   4
    ldrd      r0, r1, [r4,                              #0]
    ldrd      r2, r3, [lr],                             #8
    eors      r0, r0, r2
    eors      r1, r1, r3
    strd      r0, r1, [r4,                              #0]
    tst.w     lr,                                       #0xff
    bne       keccakf1600_round

    add       sp, sp,                                   #240
    pop       {r4-r11, pc}

    .balign   256
    .space    64
keccakf1600_round_constants:
    .word     0x00000001, 0x00000000
    .word     0x00008082, 0x00000000
    .word     0x0000808a, 0x80000000
    .word     0x80008000, 0x80000000
    .word     0x0000808b, 0x00000000
    .word     0x80000001, 0x00000000
    .word     0x80008081, 0x80000000
    .word     0x00008009, 0x80000000
    .word     0x0000008a, 0x00000000
    .word     0x00000088, 0x00000000
    .word     0x80008009, 0x00000000
    .word     0x8000000a, 0x00000000
    .word     0x8000808b, 0x00000000
    .word     0x0000008b, 0x80000000
    .word     0x00008089, 0x80000000
    .word     0x00008003, 0x80000000
    .word     0x00008002, 0x80000000
    .word     0x00000080, 0x80000000
    .word     0x0000800a, 0x00000000
    .word     0x8000000a, 0x80000000
    .word     0x80008081, 0x80000000
    .word     0x00008080, 0x80000000
    .word     0x80000001, 0x00000000
    .word     0x80008008, 0x80000000
