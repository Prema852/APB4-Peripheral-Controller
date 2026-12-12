`default_nettype none

module apb4_completer_adapter #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int WAIT_CYCLES = 0,
  parameter bit ERROR_ON_UNALIGNED = 1'b1,
  parameter bit ERROR_ON_READ_STRB = 1'b1
) (
  apb4_if.completer apb,
  csr_if.adapter     csr
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;
  localparam int unsigned BYTE_OFFSET_WIDTH = (STRB_WIDTH > 1) ? $clog2(STRB_WIDTH) : 0;
  localparam int unsigned WAIT_COUNT_WIDTH = (WAIT_CYCLES > 0) ? $clog2(WAIT_CYCLES + 1) : 1;

  logic [WAIT_COUNT_WIDTH-1:0] wait_count_q;
  logic setup_phase;
  logic access_phase;
  logic fixed_wait_done;
  logic address_unaligned;
  logic alignment_error;
  logic read_strobe_error;
  logic local_error;

  assign setup_phase = apb.PSEL && !apb.PENABLE;
  assign access_phase = apb.PSEL &&  apb.PENABLE;
  assign fixed_wait_done = (wait_count_q == '0);

  // Natural alignment is one, two, or four bytes for the supported APB4 data
  // widths.  The nested generate keeps invalid address slices out of legal
  // narrow-width configurations.
  generate
    if (DATA_WIDTH == 8) begin : gen_alignment_8
      assign address_unaligned = 1'b0;
    end
    else if (DATA_WIDTH == 16) begin : gen_alignment_16
      assign address_unaligned = apb.PADDR[0];
    end
    else if (ADDR_WIDTH >= 2) begin : gen_alignment_32
      assign address_unaligned = |apb.PADDR[1:0];
    end
    else begin : gen_invalid_alignment
      assign address_unaligned = 1'b1;
    end
  endgenerate

  assign alignment_error = ERROR_ON_UNALIGNED && address_unaligned;
  assign read_strobe_error = ERROR_ON_READ_STRB && !apb.PWRITE && (|apb.PSTRB);
  assign local_error = alignment_error || read_strobe_error;

  // The counter is loaded in every Setup phase.  Its current value is the
  // exact number of additional Access cycles that must still be consumed.
  always_ff @(posedge apb.PCLK or negedge csr.rst_n) begin
    if (!csr.rst_n) begin
      wait_count_q <= '0;
    end
    else if (setup_phase) begin
      wait_count_q <= WAIT_COUNT_WIDTH'(WAIT_CYCLES);
    end
    else if (access_phase && !fixed_wait_done) begin
      wait_count_q <= wait_count_q - 1'b1;
    end
    else if (!access_phase) begin
      wait_count_q <= '0;
    end
  end

  // Request fields are forwarded without interpretation.  APB requires them
  // to remain stable from Setup through the completing Access cycle.
  assign csr.req_write = apb.PWRITE;
  assign csr.req_addr = apb.PADDR;
  assign csr.req_wdata = apb.PWDATA;
  assign csr.req_wstrb = apb.PSTRB;
  assign csr.req_prot = apb.PPROT;

  // A local error terminates after the fixed delay without reaching the CSR
  // endpoint.  The base adapter forwards PPROT but intentionally applies no
  // protection policy.
  assign csr.req_valid = apb.PRESETn && csr.rst_n && access_phase && fixed_wait_done && !local_error;

  always_comb begin
    apb.PREADY = 1'b1;
    apb.PRDATA = '0;
    apb.PSLVERR = apb4_pkg::APB4_RESP_OKAY;

    if (apb.PRESETn && csr.rst_n && access_phase) begin
      if (!fixed_wait_done) begin
        apb.PREADY = 1'b0;
      end
      else if (local_error) begin
        apb.PSLVERR = apb4_pkg::APB4_RESP_ERROR;
      end
      else begin
        apb.PREADY = csr.rsp_ready;

        if (csr.rsp_ready) begin
          apb.PSLVERR = csr.rsp_error;

          if (!apb.PWRITE && !csr.rsp_error) begin
            apb.PRDATA = csr.rsp_rdata;
          end
        end
      end
    end
  end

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

    if (WAIT_CYCLES < 0) begin
      $fatal(1, "WAIT_CYCLES must be zero or greater");
    end

    if ($bits(apb.PADDR) != ADDR_WIDTH || $bits(csr.req_addr) != ADDR_WIDTH) begin
      $fatal(1, "APB4, CSR, and adapter address widths must match");
    end

    if ($bits(apb.PWDATA) != DATA_WIDTH ||
        $bits(apb.PRDATA) != DATA_WIDTH ||
        $bits(csr.req_wdata) != DATA_WIDTH ||
        $bits(csr.rsp_rdata) != DATA_WIDTH ||
        $bits(apb.PSTRB) != STRB_WIDTH ||
        $bits(csr.req_wstrb) != STRB_WIDTH) begin
      $fatal(1, "APB4, CSR, and adapter data widths must match");
    end
  end

endmodule : apb4_completer_adapter

`default_nettype wire
