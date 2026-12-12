`default_nettype none

module apb_gpio #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int unsigned GPIO_WIDTH = 8,
  parameter int WAIT_CYCLES = 0,
  parameter bit ERROR_ON_UNALIGNED = 1'b1,
  parameter bit ERROR_ON_READ_STRB = 1'b1,
  parameter bit ERROR_ON_RO_WRITE = 1'b0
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
  inout wire logic [GPIO_WIDTH-1:0] gpio_pins
);

  logic rst_n;
  logic [GPIO_WIDTH-1:0] gpio_dir;
  logic [GPIO_WIDTH-1:0] gpio_out;
  logic [GPIO_WIDTH-1:0] gpio_in;
  logic [GPIO_WIDTH-1:0] pin_data;
  logic [GPIO_WIDTH-1:0] pin_oe;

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

  gpio_reg_block #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .GPIO_WIDTH(GPIO_WIDTH),
    .ERROR_ON_RO_WRITE(ERROR_ON_RO_WRITE)
  ) u_gpio_reg_block (
    .csr(csr),
    .gpio_in_i(gpio_in),
    .gpio_dir_o(gpio_dir),
    .gpio_out_o(gpio_out)
  );

  gpio_core #(
    .WIDTH(GPIO_WIDTH)
  ) u_gpio_core (
    .gpio_dir_i(gpio_dir),
    .gpio_out_i(gpio_out),
    .gpio_pin_i(gpio_pins),
    .clk(PCLK),
    .rst_n(rst_n),
    .gpio_in_o(gpio_in),
    .pin_data_o(pin_data),
    .pin_oe_o(pin_oe)
  );

  // Keep tri-state logic at the top-level I/O boundary. The core itself uses
  // explicit data and output-enable signals so it remains synthesis friendly.
  generate
    for (genvar pin = 0; pin < GPIO_WIDTH; pin++) begin : gen_gpio_pins
      assign gpio_pins[pin] = pin_oe[pin] ? pin_data[pin] : 1'bz;
    end
  endgenerate

  initial begin : validate_parameters
    if (GPIO_WIDTH == 0 || GPIO_WIDTH > DATA_WIDTH) begin
      $fatal(1, "GPIO_WIDTH must be between 1 and DATA_WIDTH");
    end
  end

endmodule : apb_gpio

`default_nettype wire
