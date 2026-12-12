`default_nettype none

module apb_timer #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int WAIT_CYCLES = 0,
  parameter bit ERROR_ON_UNALIGNED = 1'b1,
  parameter bit ERROR_ON_READ_STRB = 1'b1
) (
  input wire logic PCLK,
  input wire logic PRESETn,
  input wire logic [ADDR_WIDTH-1:0] PADDR,
  input wire logic PSEL,
  input wire logic PENABLE,
  input wire logic PWRITE,
  input wire logic [DATA_WIDTH-1:0] PWDATA,
  input wire logic [(DATA_WIDTH/8)-1:0] PSTRB,
  input wire logic [2:0] PPROT,
  output logic PREADY,
  output logic [DATA_WIDTH-1:0] PRDATA,
  output logic PSLVERR,
  output logic [1:0] irq_o
);

  logic rst_n;
  logic timer_enable;
  logic [2:0] timer_prescaler;
  logic [DATA_WIDTH-1:0] timer_compare;
  logic [1:0] timer_irq_status;
  logic [1:0] timer_irq_enable;
  logic timer_value_load;
  logic [DATA_WIDTH-1:0] timer_value_load_data;
  logic timer_restart;
  logic [DATA_WIDTH-1:0] timer_value;
  logic timer_compare_event;
  logic timer_overflow_event;

  apb4_if #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) apb (
    .PCLK(PCLK),
    .PRESETn(PRESETn)
  );

  csr_if #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) csr (
    .clk(PCLK),
    .rst_n(rst_n)
  );

  assign apb.PADDR = PADDR;
  assign apb.PSEL = PSEL;
  assign apb.PENABLE = PENABLE;
  assign apb.PWRITE = PWRITE;
  assign apb.PWDATA = PWDATA;
  assign apb.PSTRB = PSTRB;
  assign apb.PPROT = PPROT;

  assign PREADY = apb.PREADY;
  assign PRDATA = apb.PRDATA;
  assign PSLVERR = apb.PSLVERR;

  reset_sync u_reset_sync (
    .clk(PCLK),
    .async_rst_n(PRESETn),
    .sync_rst_n(rst_n)
  );

  apb4_completer_adapter #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .WAIT_CYCLES(WAIT_CYCLES),
    .ERROR_ON_UNALIGNED(ERROR_ON_UNALIGNED),
    .ERROR_ON_READ_STRB(ERROR_ON_READ_STRB)
  ) u_apb4_completer_adapter (
    .apb(apb),
    .csr(csr)
  );

  timer_reg_block #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) u_timer_reg_block (
    .csr(csr),
    .timer_value_i(timer_value),
    .timer_compare_event_i(timer_compare_event),
    .timer_overflow_event_i(timer_overflow_event),
    .timer_enable_o(timer_enable),
    .timer_prescaler_o(timer_prescaler),
    .timer_compare_o(timer_compare),
    .timer_irq_status_o(timer_irq_status),
    .timer_irq_enable_o(timer_irq_enable),
    .timer_value_load_o(timer_value_load),
    .timer_value_load_data_o(timer_value_load_data),
    .timer_restart_o(timer_restart)
  );

  timer_core #(
    .DATA_WIDTH(DATA_WIDTH),
    .VALUE_RESET(timer_reg_pkg::TIMER_VALUE_RESET[DATA_WIDTH-1:0])
  ) u_timer_core (
    .clk(PCLK),
    .rst_n(rst_n),
    .timer_enable_i(timer_enable),
    .timer_prescaler_i(timer_prescaler),
    .timer_compare_i(timer_compare),
    .timer_irq_status_i(timer_irq_status),
    .timer_irq_enable_i(timer_irq_enable),
    .timer_value_load_i(timer_value_load),
    .timer_value_load_data_i(timer_value_load_data),
    .timer_restart_i(timer_restart),
    .timer_value_o(timer_value),
    .timer_compare_event_o(timer_compare_event),
    .timer_overflow_event_o(timer_overflow_event),
    .timer_irq_o(irq_o)
  );

endmodule : apb_timer

`default_nettype wire
