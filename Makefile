# Makefile repo Lab 5 - bo nhan mul16.
# Moi lenh chay tu thu muc goc cua repo. Go "make" de xem danh sach lenh.

TOP    = mul16
TB_TOP = tb_mul16_smoke
RTL   := $(wildcard rtl/*.sv)
TB    := $(wildcard tb/*.sv)

# Tham so cho lenh trace; ghi de duoc: make trace A=200 B=7 W=8
A ?= 13
B ?= 11
W ?= 4

.PHONY: help lint sim sim-icarus wave trace logs count clean bug

help:
	@echo "make lint        kiem tra RTL bang Verilator"
	@echo "make sim         mo phong $(TB_TOP) bang Verilator"
	@echo "make sim-icarus  mo phong bang Icarus Verilog"
	@echo "make wave        mo sim/dump.vcd bang GTKWave"
	@echo "make trace       bang tung chu ky cua mo hinh (A=$(A) B=$(B) W=$(W))"
	@echo "make logs        tong hop ket qua logs/ bang Tcl"
	@echo "make count       dem so dong cac file .sv"
	@echo "make clean       xoa thu muc sim"
		@echo "make bug N=<1..5> mo phong voi ban RTL loi so N"

lint:
	verilator --lint-only -Wall -Wno-fatal --top-module $(TOP) $(RTL)

sim:
	@mkdir -p sim
	verilator --binary --timing --trace -Wno-fatal -j 0 --top-module $(TB_TOP) -Mdir sim/obj $(RTL) $(TB)
	./sim/obj/V$(TB_TOP)

sim/$(TB_TOP).vvp: $(RTL) $(TB)
	@mkdir -p sim
	iverilog -g2012 -s $(TB_TOP) -o $@ $^

sim-icarus: sim/$(TB_TOP).vvp
	vvp -n $<

wave:
	gtkwave sim/dump.vcd &

trace:
	python3 sw/model/mul_model.py $(A) $(B) --w $(W)

logs:
	tclsh sw/scripts/tong_hop_log.tcl logs

count:
	wc -l $(RTL) $(TB)

clean:
	rm -rf sim
		# Lab 5: chay testbench voi ban RTL loi so N cua giang vien
N ?= 1
bug:
	@mkdir -p sim
	verilator --binary --timing --trace -Wno-fatal -j 0 --top-module $(TB_TOP) -Mdir sim/obj_bug$(N)_$(TB_TOP) rtl_loi/mul16_1$(N).sv $(TB)
	./sim/obj_bug$(N)_$(TB_TOP)/V$(TB_TOP)
