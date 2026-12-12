// Complete APB4 GPIO + Timer reference subsystem RTL build.
-f sim/rtl_common.f

rtl/apb4/apb4_addr_decoder.sv
rtl/apb4/apb4_default_responder.sv
rtl/apb4/apb4_interconnect.sv

rtl/peripherals/gpio/gpio_reg_pkg.sv
rtl/peripherals/gpio/gpio_reg_block.sv
rtl/peripherals/gpio/gpio_core.sv
rtl/peripherals/gpio/apb_gpio.sv

rtl/peripherals/timer/timer_reg_pkg.sv
rtl/peripherals/timer/timer_reg_block.sv
rtl/peripherals/timer/timer_core.sv
rtl/peripherals/timer/apb_timer.sv

rtl/subsystem/apb_subsystem.sv
