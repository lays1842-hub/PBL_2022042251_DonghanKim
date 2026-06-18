# Option B: continuously mirror switches[7:0] to PWM duty.
# MMIO: switches=0x90, pwm_duty=0x98, pwm_enable=0x9c.

        addi $t0, $zero, 1
        sw   $t0, 0x9c($zero)

loop:   lw   $t1, 0x90($zero)
        sw   $t1, 0x98($zero)
        j    loop
        nop                     # Safe jump delay slot
