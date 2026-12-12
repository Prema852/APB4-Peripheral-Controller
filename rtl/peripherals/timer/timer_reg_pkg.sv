`default_nettype none

package timer_reg_pkg;

  localparam int unsigned TIMER_NUM_REGS = 5;
  localparam int unsigned TIMER_REG_STRIDE_BYTES = 4;

  // Peripheral-local byte offsets. The fixed four-byte stride provides one
  // software-visible register map for every supported APB4 data width.
  localparam int unsigned TIMER_VALUE_OFFSET = 32'h0000_0000;
  localparam int unsigned TIMER_CTRL_OFFSET = 32'h0000_0004;
  localparam int unsigned TIMER_COMPARE_OFFSET = 32'h0000_0008;
  localparam int unsigned TIMER_STATUS_OFFSET = 32'h0000_000c;
  localparam int unsigned TIMER_IRQ_ENABLE_OFFSET = 32'h0000_0010;

  localparam int unsigned TIMER_REG_SPACE_BYTES = TIMER_NUM_REGS * TIMER_REG_STRIDE_BYTES;
  localparam int unsigned TIMER_MIN_ADDR_WIDTH = $clog2(TIMER_REG_SPACE_BYTES);

  // TIMER_VALUE is sourced by the functional core. A software write generates
  // a completion-qualified counter-load command with byte-merged data.
  // TIMER_COMPARE stores the terminal count. A non-zero-strobe write also
  // generates a completion-qualified restart command for the counter. A value
  // of zero disables compare-match events; overflow detection remains active.
  // TIMER_STATUS bits are sticky hardware-set/W1C fields; a hardware event wins
  // over a simultaneous software clear. IRQ-enable bits follow the same event
  // ordering as TIMER_STATUS.
  localparam csr_pkg::csr_access_e TIMER_VALUE_ACCESS = csr_pkg::CSR_ACCESS_RW;
  localparam csr_pkg::csr_access_e TIMER_CTRL_ACCESS = csr_pkg::CSR_ACCESS_RW;
  localparam csr_pkg::csr_access_e TIMER_COMPARE_ACCESS = csr_pkg::CSR_ACCESS_RW;
  localparam csr_pkg::csr_access_e TIMER_STATUS_ACCESS = csr_pkg::CSR_ACCESS_W1C;
  localparam csr_pkg::csr_access_e TIMER_IRQ_ENABLE_ACCESS = csr_pkg::CSR_ACCESS_RW;

  localparam int unsigned TIMER_CTRL_ENABLE_BIT = 0;
  localparam int unsigned TIMER_CTRL_PRESCALER_LSB = 1;
  localparam int unsigned TIMER_CTRL_PRESCALER_WIDTH = 3;
  localparam logic [31:0] TIMER_CTRL_IMPLEMENTED_MASK = 32'h0000_000f;

  localparam int unsigned TIMER_STATUS_COMPARE_BIT = 0;
  localparam int unsigned TIMER_STATUS_OVERFLOW_BIT = 1;
  localparam logic [31:0] TIMER_STATUS_IMPLEMENTED_MASK = 32'h0000_0003;

  localparam logic [31:0] TIMER_IRQ_ENABLE_IMPLEMENTED_MASK = 32'h0000_0003;

  localparam logic [31:0] TIMER_VALUE_RESET = 32'h0000_0000;
  localparam logic [31:0] TIMER_CTRL_RESET = 32'h0000_0000;
  localparam logic [31:0] TIMER_COMPARE_RESET = 32'h0000_0000;
  localparam logic [31:0] TIMER_STATUS_RESET = 32'h0000_0000;
  localparam logic [31:0] TIMER_IRQ_ENABLE_RESET = 32'h0000_0000;

endpackage : timer_reg_pkg

`default_nettype wire
