`default_nettype none

module apb_subsystem #(
  parameter int unsigned ADDR_WIDTH = 16,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int unsigned GPIO_WIDTH = 8,
  parameter int unsigned REGION_ADDR_WIDTH = 12,
  parameter logic [ADDR_WIDTH-1:0] GPIO_BASE_ADDR = '0,
  parameter logic [ADDR_WIDTH-1:0] TIMER_BASE_ADDR = ADDR_WIDTH'(1) << REGION_ADDR_WIDTH,
  parameter int GPIO_WAIT_CYCLES = 0,
  parameter int TIMER_WAIT_CYCLES = 0,
  parameter bit ERROR_ON_UNALIGNED = 1'b1,
  parameter bit ERROR_ON_READ_STRB = 1'b1,
  parameter bit GPIO_ERROR_ON_RO_WRITE = 1'b0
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
  inout wire logic [GPIO_WIDTH-1:0] gpio_pins,
  output logic [1:0] timer_irq_o
);

  localparam int unsigned NUM_SLAVES = 2;
  localparam int unsigned GPIO_PORT = 0;
  localparam int unsigned TIMER_PORT = 1;
  localparam int unsigned MIN_REGION_ADDR_WIDTH =
      (gpio_reg_pkg::GPIO_MIN_ADDR_WIDTH > timer_reg_pkg::TIMER_MIN_ADDR_WIDTH)
          ? gpio_reg_pkg::GPIO_MIN_ADDR_WIDTH
          : timer_reg_pkg::TIMER_MIN_ADDR_WIDTH;
  localparam logic [ADDR_WIDTH-1:0] REGION_ADDR_MASK = {ADDR_WIDTH{1'b1}} << REGION_ADDR_WIDTH;
  localparam logic [ADDR_WIDTH-1:0] SLAVE_BASE_ADDR [NUM_SLAVES] = '{GPIO_BASE_ADDR, TIMER_BASE_ADDR};
  localparam logic [ADDR_WIDTH-1:0] SLAVE_ADDR_MASK [NUM_SLAVES] = '{REGION_ADDR_MASK, REGION_ADDR_MASK};

  logic [NUM_SLAVES-1:0][ADDR_WIDTH-1:0] m_paddr;
  logic [NUM_SLAVES-1:0] m_psel;
  logic [NUM_SLAVES-1:0] m_penable;
  logic [NUM_SLAVES-1:0] m_pwrite;
  logic [NUM_SLAVES-1:0][DATA_WIDTH-1:0] m_pwdata;
  logic [NUM_SLAVES-1:0][(DATA_WIDTH/8)-1:0] m_pstrb;
  logic [NUM_SLAVES-1:0][2:0] m_pprot;
  logic [NUM_SLAVES-1:0] m_pready;
  logic [NUM_SLAVES-1:0][DATA_WIDTH-1:0] m_prdata;
  logic [NUM_SLAVES-1:0] m_pslverr;

  apb4_interconnect #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .NUM_SLAVES(NUM_SLAVES),
    .SLAVE_BASE_ADDR(SLAVE_BASE_ADDR),
    .SLAVE_ADDR_MASK(SLAVE_ADDR_MASK)
  ) u_apb4_interconnect (
    .PCLK(PCLK),
    .PRESETn(PRESETn),
    .s_paddr_i(PADDR),
    .s_psel_i(PSEL),
    .s_penable_i(PENABLE),
    .s_pwrite_i(PWRITE),
    .s_pwdata_i(PWDATA),
    .s_pstrb_i(PSTRB),
    .s_pprot_i(PPROT),
    .s_pready_o(PREADY),
    .s_prdata_o(PRDATA),
    .s_pslverr_o(PSLVERR),
    .m_paddr_o(m_paddr),
    .m_psel_o(m_psel),
    .m_penable_o(m_penable),
    .m_pwrite_o(m_pwrite),
    .m_pwdata_o(m_pwdata),
    .m_pstrb_o(m_pstrb),
    .m_pprot_o(m_pprot),
    .m_pready_i(m_pready),
    .m_prdata_i(m_prdata),
    .m_pslverr_i(m_pslverr)
  );

  apb_gpio #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .GPIO_WIDTH(GPIO_WIDTH),
    .WAIT_CYCLES(GPIO_WAIT_CYCLES),
    .ERROR_ON_UNALIGNED(ERROR_ON_UNALIGNED),
    .ERROR_ON_READ_STRB(ERROR_ON_READ_STRB),
    .ERROR_ON_RO_WRITE(GPIO_ERROR_ON_RO_WRITE)
  ) u_gpio (
    .PCLK(PCLK),
    .PRESETn(PRESETn),
    .PADDR(m_paddr[GPIO_PORT]),
    .PSEL(m_psel[GPIO_PORT]),
    .PENABLE(m_penable[GPIO_PORT]),
    .PWRITE(m_pwrite[GPIO_PORT]),
    .PWDATA(m_pwdata[GPIO_PORT]),
    .PSTRB(m_pstrb[GPIO_PORT]),
    .PPROT(m_pprot[GPIO_PORT]),
    .PREADY(m_pready[GPIO_PORT]),
    .PRDATA(m_prdata[GPIO_PORT]),
    .PSLVERR(m_pslverr[GPIO_PORT]),
    .gpio_pins(gpio_pins)
  );

  apb_timer #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH),
    .WAIT_CYCLES(TIMER_WAIT_CYCLES),
    .ERROR_ON_UNALIGNED(ERROR_ON_UNALIGNED),
    .ERROR_ON_READ_STRB(ERROR_ON_READ_STRB)
  ) u_timer (
    .PCLK(PCLK),
    .PRESETn(PRESETn),
    .PADDR(m_paddr[TIMER_PORT]),
    .PSEL(m_psel[TIMER_PORT]),
    .PENABLE(m_penable[TIMER_PORT]),
    .PWRITE(m_pwrite[TIMER_PORT]),
    .PWDATA(m_pwdata[TIMER_PORT]),
    .PSTRB(m_pstrb[TIMER_PORT]),
    .PPROT(m_pprot[TIMER_PORT]),
    .PREADY(m_pready[TIMER_PORT]),
    .PRDATA(m_prdata[TIMER_PORT]),
    .PSLVERR(m_pslverr[TIMER_PORT]),
    .irq_o(timer_irq_o)
  );

  initial begin : validate_parameters
    if (REGION_ADDR_WIDTH < MIN_REGION_ADDR_WIDTH) begin
      $fatal(1, "REGION_ADDR_WIDTH must be at least %0d to contain all peripheral registers", MIN_REGION_ADDR_WIDTH);
    end

    if (REGION_ADDR_WIDTH >= ADDR_WIDTH) begin
      $fatal(1, "REGION_ADDR_WIDTH must be less than ADDR_WIDTH");
    end
  end

endmodule : apb_subsystem

`default_nettype wire
