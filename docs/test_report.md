# Test Report — Pipelined MIPS PWM Motor Controller

## 1. Motor profile verification

Implemented profile: **Option B — switch-controlled duty**.

![Option B waveform](waveform_profile.png)

The testbench drives `switches` through 0, 64, 128, and 255. The assembly loop loads address `0x90` and stores the result to `0x98`; therefore the duty register follows each stable input after normal pipeline latency. The first graph overlays input and duty. The PWM graphs show pulse width increasing with the register value. The test is self-checking and reports a failure if any expected value does not reach the duty register.

## 2. Edge cases tested

### Enable equals zero

Reset clears `pwm_en`, and the PWM module drives its output low whenever enable is zero. The integration test also forces the peripheral disabled after the profile sequence and verifies `pwm_out === 0`.

### Duty boundaries: 0 and 255

Duty 0 makes `counter < duty` false for all 256 counts, so the output remains low. Duty 255 makes it true for counter values 0 through 254, producing 255 high clocks and one low clock per period. This is the expected result of the required 8-bit comparator architecture.

### Switches change faster than the software loop

The test changes switches from 10 to 240 only two clocks apart. The CPU is allowed to miss the short-lived intermediate value; the check verifies that the latest stable value, 240, reaches the duty register within 40 clocks. This matches sampled-input behavior rather than incorrectly promising that every transient is captured.

## 3. Reproduction

```sh
make
make plot
```

Expected final console line:

```text
ALL INTEGRATION TESTS PASSED
```

`wave.vcd` is the full GTKWave source, `waveform.csv` is the sampled trace used for the figure, and `docs/waveform_profile.png` is the rendered report evidence.
