`default_nettype none

package gpio_reg_pkg;

  localparam int unsigned GPIO_NUM_REGS = 3;
  localparam int unsigned GPIO_REG_STRIDE_BYTES = 4;

  // Peripheral-local byte offsets.  The fixed four-byte stride keeps one
  // software-visible map for all supported APB4 data widths.
  localparam int unsigned GPIO_DIR_OFFSET = 32'h0000_0000;
  localparam int unsigned GPIO_OUT_OFFSET = 32'h0000_0004;
  localparam int unsigned GPIO_IN_OFFSET = 32'h0000_0008;

  localparam int unsigned GPIO_REG_SPACE_BYTES = GPIO_NUM_REGS * GPIO_REG_STRIDE_BYTES;
  localparam int unsigned GPIO_MIN_ADDR_WIDTH = $clog2(GPIO_REG_SPACE_BYTES);

  // GPIO_DIR[pin]: 0 selects input, 1 selects output.
  // GPIO_OUT[pin]: value driven when the corresponding direction bit is 1.
  // GPIO_IN[pin]:  synchronized pin value supplied by the functional core.
  // Bits above GPIO_WIDTH are reserved, read as zero, and ignore writes.
  localparam csr_pkg::csr_access_e GPIO_DIR_ACCESS = csr_pkg::CSR_ACCESS_RW;
  localparam csr_pkg::csr_access_e GPIO_OUT_ACCESS = csr_pkg::CSR_ACCESS_RW;
  localparam csr_pkg::csr_access_e GPIO_IN_ACCESS = csr_pkg::CSR_ACCESS_RO;

  localparam logic [31:0] GPIO_DIR_RESET = 32'h0000_0000;
  localparam logic [31:0] GPIO_OUT_RESET = 32'h0000_0000;

endpackage : gpio_reg_pkg

`default_nettype wire
