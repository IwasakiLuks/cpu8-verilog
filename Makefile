IVERILOG ?= iverilog
VVP ?= vvp
BUILD_DIR ?= build

RTL := rtl/cpu8.v

.DEFAULT_GOAL := check
.PHONY: check test demo waves clean

check: test demo

test: $(BUILD_DIR)/cpu8_tb.vvp
	$(VVP) "$<"

demo: $(BUILD_DIR)/demo_tb.vvp
	$(VVP) "$<"

waves: $(BUILD_DIR)/demo_tb.vvp
	$(VVP) "$<" "+vcd=$(BUILD_DIR)/cpu8.vcd"

$(BUILD_DIR)/cpu8_tb.vvp: $(RTL) tb/cpu8_tb.v
	mkdir -p "$(@D)"
	$(IVERILOG) -g2012 -Wall -s cpu8_tb -o "$@" $^

$(BUILD_DIR)/demo_tb.vvp: $(RTL) tb/demo_tb.v
	mkdir -p "$(@D)"
	$(IVERILOG) -g2012 -Wall -s demo_tb -o "$@" $^

clean:
	rm -f "$(BUILD_DIR)/cpu8_tb.vvp" "$(BUILD_DIR)/demo_tb.vvp" "$(BUILD_DIR)/cpu8.vcd"
