// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    li      t0, 0           # t0 暫存累加結果
1:
    beq     a1, zero, 3f    # 乘數的 bits 都處理完了
    andi    t1, a1, 1       # 取乘數的最低位
    beq     t1, zero, 2f    # 這一位是 0，就跳過加法
    add     t0, t0, a0
2:
    slli    a0, a0, 1       # 被乘數左移，準備下一位
    srli    a1, a1, 1       # 乘數右移，把下一位移到最右邊
    j       1b
3:
    mv      a0, t0          # 回傳值放在 a0
    ret
    .size quiz_mulu, .-quiz_mulu

    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    addi    sp, sp, -16
    sw      ra, 12(sp)
    xor     t0, a0, a1
    sw      t0, 8(sp)
    bge     a0, zero, .Lar_q_a
    neg     a0, a0
.Lar_q_a:
    bge     a1, zero, .Lar_q_b
    neg     a1, a1
.Lar_q_b:
    call    quiz_mulu
    lui     t0, 4
    add     a0, a0, t0
    srli    a0, a0, 15
    lw      t0, 8(sp)
    bge     t0, zero, .Lar_q_done
    neg     a0, a0
.Lar_q_done:
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_qmul15, .-quiz_qmul15

    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    li      t0, 0
    li      t1, 1
    srli    t2, a0, 1
.Lar_div_align:
    bltu    t2, a1, .Lar_div_bit
    slli    a1, a1, 1
    slli    t1, t1, 1
    j       .Lar_div_align
.Lar_div_bit:
    bltu    a0, a1, .Lar_div_next
    sub     a0, a0, a1
    or      t0, t0, t1
.Lar_div_next:
    srli    a1, a1, 1
    srli    t1, t1, 1
    bne     t1, zero, .Lar_div_bit
    mv      a1, a0
    mv      a0, t0
    ret
    .size quiz_udivmod, .-quiz_udivmod

    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    li      t0, 0
    lui     t1, 0x40000
.Lar_sqrt_align:
    bgeu    a0, t1, .Lar_sqrt_bit
    srli    t1, t1, 2
    j       .Lar_sqrt_align
.Lar_sqrt_bit:
    beq     t1, zero, .Lar_sqrt_done
    add     t2, t0, t1
    srli    t0, t0, 1
    bltu    a0, t2, .Lar_sqrt_next
    sub     a0, a0, t2
    add     t0, t0, t1
.Lar_sqrt_next:
    srli    t1, t1, 2
    j       .Lar_sqrt_bit
.Lar_sqrt_done:
    mv      a1, a0
    mv      a0, t0
    ret
    .size quiz_isqrt, .-quiz_isqrt

    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    bge     a1, a0, 1f
    mv      a0, a1
1:
    ret
    .size quiz_smin, .-quiz_smin

    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    li      t0, 0
    srli    t1, a0, 16
    bne     t1, zero, .Lar_clz8
    addi    t0, t0, 16
    slli    a0, a0, 16
.Lar_clz8:
    srli    t1, a0, 24
    bne     t1, zero, .Lar_clz4
    addi    t0, t0, 8
    slli    a0, a0, 8
.Lar_clz4:
    srli    t1, a0, 28
    bne     t1, zero, .Lar_clz2
    addi    t0, t0, 4
    slli    a0, a0, 4
.Lar_clz2:
    srli    t1, a0, 30
    bne     t1, zero, .Lar_clz1
    addi    t0, t0, 2
    slli    a0, a0, 2
.Lar_clz1:
    srli    t1, a0, 31
    xori    t1, t1, 1
    add     a0, t0, t1
    ret
    .size quiz_clz5, .-quiz_clz5
