SRC = mips.v control_unit.v hazard_unit.v main_decoder.v alu_decoder.v \
      datapath.v pc.v instruction_memory.v reg_file.v alu.v \
      data_memory.v pwm_controller.v
TB = mips_tb.v
OUT = mips.out
VCD = wave.vcd

.PHONY: all compile run plot wave clean

all: compile run

compile:
	iverilog -g2012 -Wall -o $(OUT) $(TB) $(SRC)

run:
	vvp -n $(OUT)

plot: all
	python render_waveform.py

wave: all
	gtkwave $(VCD)

clean:
	rm -f $(OUT) $(VCD) waveform.csv docs/waveform_profile.png
