// SPDX-License-Identifier: MIT

    .text
    .globl main
    .type main, @function
main:
    li      t0, 8
    li      t1, 7
    la      t2, q2_source
    nop
    nop

t4_q2_loop:
    lw      a1, 8(t2)
    nop
    sw      t1, 4(a1)
    addi    t0, t0, -1
    nop
    nop
    bne     t0, zero, t4_q2_loop

t4_q2_done:
    la      t2, q2_target
    lw      t3, 4(t2)
    xor     a0, t3, t1
    snez    a0, a0
    ret
    .size main, .-main

    .data
    .balign 4
q2_source:
    .word   0, 0, q2_target
q2_target:
    .word   0, 0
