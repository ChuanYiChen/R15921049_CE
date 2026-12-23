#include "params.h"

  .syntax       unified
  .thumb

  .text
  .align        2

  @             One packed butterfly pair; r10 contains the Plantard-encoded root.
  .macro        PLANTARD_PAIR
  ldr           r0, [r8],                                                                                #4
  ldr           r1, [r9],                                                                                #4
  smulwb        r2, r10, r1
  smlabb        r2, r2, r11, r12
  asr           r2, r2,                                                                                  #16
  smulwt        r3, r10, r1
  smlabb        r3, r3, r11, r12
  asr           r3, r3,                                                                                  #16
  pkhbt         r2, r2, r3, lsl                                                                          #16
  sadd16        r3, r0, r2
  ssub16        r0, r0, r2
  str           r3, [r8,                                                                                 #-4]
  str           r0, [r9,                                                                                 #-4]
  .endm

  .global       KYBER_NAMESPACE(ntt)
  .type         KYBER_NAMESPACE(ntt), %function
  .thumb_func
KYBER_NAMESPACE(ntt):
  push          {r4-r11, lr}

  add           r6, r0,                                                                                  #512
  movs          r4,                                                                                      #128
  ldr           r7, =KYBER_NAMESPACE(plantard_zetas)
  add           r7, r7,                                                                                  #4
  movw          r11,                                                                                     #3329
  movw          r12,                                                                                     #26632

1:
  sub           r8, r6,                                                                                  #512
2:
  ldr           r10, [r7],                                                                               #4
  add           r9, r8, r4, lsl                                                                          #1
  cmp           r4,                                                                                      #8
  blo           4f
  mov           r5, r4, lsr                                                                              #3
3:
  .rept         4
  PLANTARD_PAIR
  .endr
  subs          r5, r5,                                                                                  #1
  bne           3b
  b             5f

4:
  mov           r5, r4, lsr                                                                              #1
6:
  PLANTARD_PAIR
  subs          r5, r5,                                                                                  #1
  bne           6b

5:
  mov           r8, r9
  cmp           r8, r6
  blo           2b

  lsrs          r4, r4,                                                                                  #1
  cmp           r4,                                                                                      #1
  bhi           1b

  pop           {r4-r11, pc}
  .size         KYBER_NAMESPACE(ntt), .-KYBER_NAMESPACE(ntt)

  .section      .rodata
  .align        2
  .type         KYBER_NAMESPACE(plantard_zetas), %object
  .global       KYBER_NAMESPACE(plantard_zetas)
KYBER_NAMESPACE(plantard_zetas):
  @             T = round(root * 2^32 / 3329); SMULW/SMLABB compute ((int16_t)(T*a >> 16)*q + 8q) >> 16.
  .word         1290167, -2064267850, -966335387, -51606696
  .word         -886345008, 812805466, -1847519726, 1094061961
  .word         1370157786, -1819136043, 249002309, 1028263423
  .word         -700560902, -89021551, 734105254, -2042335004
  .word         381889552, -1137927652, 1727534157, 1904287092
  .word         -365117376, 72249375, -1404992306, 1719793153
  .word         1839778722, -1593356747, 690239562, -576704831
  .word         -1207596692, -580575333, -1748176836, 1059227441
  .word         372858380, 427045412, -98052723, -2029433330
  .word         1544330385, -1322421592, -1357256112, -1643673276
  .word         838608814, -1744306333, -1052776604, 815385801
  .word         -598637677, 42575524, 1703020976, -1824296713
  .word         -1303069080, 1851390228, 1041165097, 583155668
  .word         1855260730, -594767174, 1979116801, -1195985186
  .word         -879894171, -918599193, 1910737929, 836028479
  .word         -1103093132, -282546662, 1583035408, 1174052340
  .word         21932846, -732815087, 752167598, -877313836
  .word         2112004044, 932791035, -1343064270, 1419184147
  .word         1817845876, -860541660, -61928036, 300609006
  .word         975366559, -1513366368, -405112566, -359956706
  .word         -2097812203, 2130066388, -696690399, -1986857806
  .word         -1912028096, 1228239371, 1884934581, -828287475
  .word         1211467195, -1317260922, -1150829327, -1214047529
  .word         945692709, -1279846067, 345764865, 826997308
  .word         2043625172, -1330162596, -1666896289, -140628247
  .word         483812777, -1006330577, -1598517417, 2122325384
  .word         1371447953, 411563403, -717333078, 976656727
  .word         -1586905910, 723783915, -1113414472, -948273044
  .word         -677337888, 1408862808, 519937465, 1323711759
  .word         1474661346, -1521107372, -714752743, 1143088322
  .word         -2073299022, 1563682897, -1877193576, 1327582261
  .word         -1572714068, -508325958, 1141798155, -1515946703
  .size         KYBER_NAMESPACE(plantard_zetas), .-KYBER_NAMESPACE(plantard_zetas)

  .section      .note.GNU-stack,"",%progbits
