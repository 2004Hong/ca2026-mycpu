// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    slli    t0, a0, 2
    add     t0, t0, a0      # 5p
    slli    t1, t0, 4
    sub     t0, t1, t0      # 75p
    slli    t0, t0, 4
    slli    t1, a0, 1
    add     t1, t1, a0      # 3p
    sub     t0, t0, t1      # 1197p
    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank

    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 7
    slli    a0, a0, 1
    add     a0, a0, t0
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    add     a0, a0, t0
    ret
    .size quiz_slot, .-quiz_slot

    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    slli    t0, a0, 7
    slli    a0, a0, 1
    add     a0, a0, t0
    slli    t0, a1, 7
    slli    a1, a1, 1
    add     a1, a1, t0
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    add     a0, a0, t0
    add     a1, a1, t0
    addi    t1, a1, 128
.Lnn_copy_word:
    lw      t0, 0(a1)
    sw      t0, 0(a0)
    addi    a1, a1, 4
    addi    a0, a0, 4
    bne     a1, t1, .Lnn_copy_word
    lhu     t0, 0(a1)
    sh      t0, 0(a0)
    ret
    .size quiz_state_copy, .-quiz_state_copy

    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    # Move the sign of b to a, leaving a nonnegative multiplier.
    bge     a1, zero, .Lnn_mul_start
    neg     a1, a1
    neg     a0, a0
.Lnn_mul_start:
    li      t0, 0
.Lnn_mul_bit:
    beq     a1, zero, .Lnn_mul_done
    andi    t1, a1, 1
    beq     t1, zero, .Lnn_mul_next
    add     t0, t0, a0
.Lnn_mul_next:
    slli    a0, a0, 1
    srli    a1, a1, 1
    j       .Lnn_mul_bit
.Lnn_mul_done:
    mv      a0, t0
    ret
    .size quiz_mul16, .-quiz_mul16

    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    addi    sp, sp, -32
    sw      ra, 28(sp)
    sw      s0, 24(sp)
    sw      s1, 20(sp)
    sw      s2, 16(sp)
    sw      s3, 12(sp)
    sw      s4, 8(sp)

    mv      s0, a0
    mv      s1, a1
    addi    s4, a1, 50
    lh      s2, 48(s1)
    slli    s2, s2, 12
    li      s3, 8
.Lnn_net_layer:
    lh      a0, 0(s1)
    mv      a1, s0
    call    quiz_mul16
    srai    a0, a0, 12
    lh      t0, 16(s1)
    add     a0, a0, t0
    mv      a1, a0
    mv      a0, s4
    call    .Lnn_activate

    mv      a1, a0
    lh      a0, 32(s1)
    call    quiz_mul16
    add     s2, s2, a0
    addi    s1, s1, 2
    addi    s3, s3, -1
    bne     s3, zero, .Lnn_net_layer

    srai    a0, s2, 12
    lw      s4, 8(sp)
    lw      s3, 12(sp)
    lw      s2, 16(sp)
    lw      s1, 20(sp)
    lw      s0, 24(sp)
    lw      ra, 28(sp)
    addi    sp, sp, 32
    ret

.Lnn_activate:
    addi    sp, sp, -16
    sw      ra, 12(sp)
    li      t0, 16384
    add     a1, a1, t0
    bge     a1, zero, .Lnn_act_high
    li      a1, 0
.Lnn_act_high:
    li      t0, 32767
    bge     t0, a1, .Lnn_act_interp
    mv      a1, t0
.Lnn_act_interp:
    srli    t0, a1, 10
    slli    t0, t0, 1
    add     t0, a0, t0
    lh      t1, 0(t0)
    lh      a0, 2(t0)
    sw      t1, 8(sp)
    sub     a0, a0, t1
    andi    a1, a1, 1023
    call    quiz_mul16
    srai    a0, a0, 10
    lw      t1, 8(sp)
    add     a0, a0, t1
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
    .size quiz_net, .-quiz_net

    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    beq     a0, zero, .Lnn_dfs_base
    addi    sp, sp, -16
    sw      ra, 12(sp)
    xor     t0, a0, a1
    sw      t0, 8(sp)
    addi    a0, a0, -1
    call    quiz_dfs
    lw      t0, 8(sp)
    add     a0, a0, t0
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
.Lnn_dfs_base:
    mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
