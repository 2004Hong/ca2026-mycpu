// SPDX-License-Identifier: MIT

    .text
    .globl main
    .type main, @function
main:
    li      t0, 8

t4_q3_loop:
    nop
    nop
    csrr    t1, mhpmcounter3
    addi    t2, t1, 1
    addi    t0, t0, -1
    nop
    nop
    bne     t0, zero, t4_q3_loop

t4_q3_done:
    li      a0, 0
    ret
    .size main, .-main
