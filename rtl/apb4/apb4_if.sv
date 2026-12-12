`default_nettype none

interface apb4_if #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32
) (
  input wire logic PCLK,
  input wire logic PRESETn
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;
  localparam int unsigned BYTE_OFFSET_WIDTH = (STRB_WIDTH > 1) ? $clog2(STRB_WIDTH) : 0;

  // Requester-to-Completer signals.
  logic [ADDR_WIDTH-1:0] PADDR;
  logic PSEL;
  logic PENABLE;
  logic PWRITE;
  logic [DATA_WIDTH-1:0] PWDATA;
  logic [STRB_WIDTH-1:0] PSTRB;
  logic [2:0] PPROT;

  // Completer-to-Requester signals.
  logic PREADY;
  logic [DATA_WIDTH-1:0] PRDATA;
  logic PSLVERR;

  modport requester (
    input PCLK,
    input PRESETn,
    output PADDR,
    output PSEL,
    output PENABLE,
    output PWRITE,
    output PWDATA,
    output PSTRB,
    output PPROT,
    input PREADY,
    input PRDATA,
    input PSLVERR
  );

  modport completer (
    input PCLK,
    input PRESETn,
    input PADDR,
    input PSEL,
    input PENABLE,
    input PWRITE,
    input PWDATA,
    input PSTRB,
    input PPROT,
    output PREADY,
    output PRDATA,
    output PSLVERR
  );

  // Passive view used by protocol checkers and verification monitors.
  modport monitor (
    input PCLK,
    input PRESETn,
    input PADDR,
    input PSEL,
    input PENABLE,
    input PWRITE,
    input PWDATA,
    input PSTRB,
    input PPROT,
    input PREADY,
    input PRDATA,
    input PSLVERR
  );

  initial begin : validate_parameters
    if (ADDR_WIDTH == 0 || ADDR_WIDTH > 32) begin
      $fatal(1, "ADDR_WIDTH must be between 1 and 32 bits");
    end

    if (!(DATA_WIDTH == 8 || DATA_WIDTH == 16 || DATA_WIDTH == 32)) begin
      $fatal(1, "DATA_WIDTH must be 8, 16, or 32 bits");
    end

    if (ADDR_WIDTH < BYTE_OFFSET_WIDTH) begin
      $fatal(1, "ADDR_WIDTH is too small for the selected DATA_WIDTH");
    end
  end

endinterface : apb4_if

`default_nettype wire
