# Design Report — Pipelined MIPS PWM Motor Controller

## 1. Introduction

This project combines a five-stage pipelined MIPS processor, memory-mapped I/O (MMIO), and an 8-bit PWM peripheral into one software-controlled embedded system. The processor executes ordinary `lw` and `sw` instructions to read an external switch value and control motor power. The value of the project is the end-to-end integration: an assembly instruction passes through the CPU pipeline, reaches an address decoder, updates a hardware register, and changes a timed output waveform.

## 2. System architecture

```text
                             forwarding / stall / flush
                                      |
switches -> data memory/MMIO <-> IF -> ID -> EX -> MEM -> WB
                |                              |
                |                         address + write data
                v
        duty[7:0], enable
                |
        +-------v--------+
clk --->| 8-bit counter  |---+
        +----------------+   | counter < duty
                             +---------------> pwm_out
```

The instruction memory loads `memfile.dat` and supplies instructions to the IF stage. The program counter chooses sequential, branch, or jump targets. The register file provides two operands in ID and accepts results in WB. The ALU performs arithmetic, comparison, and effective-address calculation in EX. Pipeline registers separate IF/ID, ID/EX, EX/MEM, and MEM/WB.

The control unit decodes R-, I-, and J-type instructions. Branch equality is resolved in ID to reduce the taken-branch penalty. The hazard unit forwards newer values from MEM or WB to EX operands and the ID branch comparator. A load-use dependency stalls IF and ID and inserts a bubble into EX. The Option B program intentionally exercises a load followed by a dependent store; the hazard machinery preserves the loaded switch value until it can be forwarded as store data.

The data-memory module is both RAM and an address-decoding bridge. Normal addresses select RAM. Addresses `0x90`, `0x98`, and `0x9c` select peripheral paths. The PWM controller is deliberately independent of the CPU pipeline: once enabled, it advances on every clock even while the CPU stalls or jumps.

## 3. MMIO design

| Address | Device | Direction | Behavior |
|---:|---|---|---|
| `0x0000+` | RAM | read/write | word-indexed storage |
| `0x0090` | switches | read-only | returns `{24'b0, switches}` |
| `0x0098` | PWM duty | write | latches `write_data[7:0]` |
| `0x009C` | PWM enable | write | latches `write_data[0]` |

The combinational read `case` makes data available during the memory stage without adding another cycle. A read of `0x90` selects the external input; other non-peripheral reads select RAM. Writes occur at the rising clock edge so that RAM and peripheral state change once, at a well-defined instant. Writes to the read-only switch address are explicitly ignored. Active-low reset clears duty and enable so the motor output starts safely at zero.

For `sw $t1, 0x98($zero)`, the ALU adds the sign-extended offset to register zero. The EX/MEM register carries address `0x98`, the forwarded `$t1` value, and the write enable into MEM. At the next rising edge, address decoding latches the low eight bits into `pwm_duty`.

## 4. PWM controller design

The peripheral contains an 8-bit free-running counter and a comparator. When enabled, the counter increments modulo 256. The output is high when `counter < duty_cycle`; otherwise it is low. Duty 0 therefore produces no high counts, duty 128 produces 128 high counts per period (50%), and duty 255 produces 255 high counts (about 99.6%). A mathematically exact 100% output would require a special case, but the assignment defines an 8-bit counter/comparator implementation, so 255/256 is the expected maximum.

The PWM period is

```text
T_pwm = 256 × T_clk
f_pwm = f_clk / 256
```

The supplied testbench uses a 10 ns clock period, so the PWM period is 2.56 µs and frequency is 390.625 kHz. This fast simulation clock makes several complete PWM periods visible without a long run.

## 5. Software algorithm

Profile B was selected because it directly demonstrates both MMIO directions and makes the software-to-hardware relationship easy to verify at several values.

```text
enable = 1
forever:
    duty = read MMIO switches at 0x90
    write duty to PWM register at 0x98
```

The program is stored in both readable assembly (`motor_control.asm`) and hand-encoded hexadecimal (`memfile.dat`). It uses `addi`, `lw`, `sw`, and `j`. The `nop` after `j` is a safe delay-slot instruction for this CPU's early jump implementation. Unlike a ramp profile, Option B needs no delay loop: sampling as quickly as the pipeline permits minimizes input latency. If switches change multiple times within one loop, intermediate values may not be observed, but the newest stable value is copied on the next iteration.

## 6. Reflection

The hardest part was not the comparator itself, but keeping the specification consistent across ports, address decoding, software, and verification. The earlier class version described switch and LED behavior while its top-level ports did not expose switches and its testbench supplied no stimulus. End-to-end checks caught that mismatch.

With more time, I would add synthesizable board wrappers, clock division for a motor-appropriate PWM frequency, and formal assertions for pipeline hazards. I would also remove the architectural jump delay slot by flushing the sequential instruction in IF/ID, then update the software accordingly.
