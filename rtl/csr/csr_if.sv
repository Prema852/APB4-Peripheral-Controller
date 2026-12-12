`default_nettype none

interface csr_if #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32
) (
  input wire logic clk,
  input wire logic rst_n
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;
  localparam int unsigned BYTE_OFFSET_WIDTH = (STRB_WIDTH > 1) ? $clog2(STRB_WIDTH) : 0;

  // Adapter-to-register-block request.  Once valid is asserted, the adapter
  // must keep every request field stable until transfer is asserted.
  logic req_valid;
  logic req_write;
  logic [ADDR_WIDTH-1:0] req_addr;
  logic [DATA_WIDTH-1:0] req_wdata;
  logic [STRB_WIDTH-1:0] req_wstrb;
  logic [2:0] req_prot;

  // Register-block-to-adapter response.  Response data and error are valid
  // whenever req_valid and rsp_ready are both asserted.
  logic rsp_ready;
  logic [DATA_WIDTH-1:0] rsp_rdata;
  logic rsp_error;

  // Completion-qualified events.  Errored accesses complete the handshake,
  // but never generate a successful read or write side-effect qualifier.
  logic transfer;
  logic wr_en;
  logic rd_en;

  assign transfer = req_valid && rsp_ready;
  assign wr_en = transfer &&  req_write && !rsp_error;
  assign rd_en = transfer && !req_write && !rsp_error;

  // APB4 adapter side of the CSR contract.
  modport adapter (
    input clk,
    input rst_n,
    output req_valid,
    output req_write,
    output req_addr,
    output req_wdata,
    output req_wstrb,
    output req_prot,
    input rsp_ready,
    input rsp_rdata,
    input rsp_error,
    input transfer
  );

  // Peripheral register-block side of the CSR contract.
  modport register_block (
    input clk,
    input rst_n,
    input req_valid,
    input req_write,
    input req_addr,
    input req_wdata,
    input req_wstrb,
    input req_prot,
    output rsp_ready,
    output rsp_rdata,
    output rsp_error,
    input transfer,
    input wr_en,
    input rd_en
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

endinterface : csr_if

`default_nettype wire
