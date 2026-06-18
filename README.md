# Pipelined MIPS PWM Motor Controller

A five-stage pipelined MIPS CPU runs an Option B control program that continuously copies an 8-bit switch value to a memory-mapped PWM peripheral.

## System block diagram

```text
switches[7:0] -> MMIO 0x90 -> 5-stage MIPS CPU -> MMIO 0x98/0x9c
                                                        |
                                                PWM counter + comparator
                                                        |
                                                     pwm_out
```

## MMIO address map

| Address | Device | Direction | Notes |
|---:|---|---|---|
| `0x0000+` | RAM | read/write | 64 word internal data memory |
| `0x0090` | switches | read-only | zero-extended 8-bit external input |
| `0x0098` | PWM duty | write | low 8 bits; 0–255 |
| `0x009C` | PWM enable | write | bit 0; 1 enables output |

## Build and run

Requirements: Icarus Verilog and GNU Make. Python 3 + Pillow is only needed to regenerate the PNG.

```sh
make            # compile and run the self-checking integration simulation
make wave       # open wave.vcd in GTKWave
make plot       # regenerate docs/waveform_profile.png
```

The console should finish with `ALL INTEGRATION TESTS PASSED`. The waveform shows the duty register following switch values 0, 64, 128, and 255. `pwm_out` is always low at duty 0, has increasingly long high pulses at 64 and 128, and is high for 255 of every 256 counter values.

## File layout

```text
PBL_2022042251/
├── README.md, Makefile
├── motor_control.asm, memfile.dat
├── mips.v, datapath.v, data_memory.v, pwm_controller.v
├── control_unit.v, main_decoder.v, alu_decoder.v, hazard_unit.v
├── instruction_memory.v, pc.v, reg_file.v, alu.v
├── mips_tb.v, render_waveform.py
└── docs/
    ├── design_report.md
    ├── test_report.md
    └── waveform_profile.png
```

See [docs/design_report.md](docs/design_report.md) for the architecture and [docs/test_report.md](docs/test_report.md) for verification evidence.
