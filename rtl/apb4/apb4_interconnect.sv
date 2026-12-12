`default_nettype none

module apb4_interconnect #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int unsigned NUM_SLAVES = 1,
  parameter logic [ADDR_WIDTH-1:0] SLAVE_BASE_ADDR [NUM_SLAVES] = '{default: '0},
  parameter logic [ADDR_WIDTH-1:0] SLAVE_ADDR_MASK [NUM_SLAVES] = '{default: '0}
) (
  input wire logic PCLK,
  input wire logic PRESETn,

  input wire logic [ADDR_WIDTH-1:0] s_paddr_i,
  input wire logic s_psel_i,
  input wire logic s_penable_i,
  input wire logic s_pwrite_i,
  input wire logic [DATA_WIDTH-1:0] s_pwdata_i,
  input wire logic [(DATA_WIDTH/8)-1:0] s_pstrb_i,
  input wire logic [2:0] s_pprot_i,
  output logic s_pready_o,
  output logic [DATA_WIDTH-1:0] s_prdata_o,
  output logic s_pslverr_o,

  output logic [NUM_SLAVES-1:0][ADDR_WIDTH-1:0] m_paddr_o,
  output logic [NUM_SLAVES-1:0] m_psel_o,
  output logic [NUM_SLAVES-1:0] m_penable_o,
  output logic [NUM_SLAVES-1:0] m_pwrite_o,
  output logic [NUM_SLAVES-1:0][DATA_WIDTH-1:0] m_pwdata_o,
  output logic [NUM_SLAVES-1:0][(DATA_WIDTH/8)-1:0] m_pstrb_o,
  output logic [NUM_SLAVES-1:0][2:0] m_pprot_o,
  input wire logic [NUM_SLAVES-1:0] m_pready_i,
  input wire logic [NUM_SLAVES-1:0][DATA_WIDTH-1:0] m_prdata_i,
  input wire logic [NUM_SLAVES-1:0] m_pslverr_i
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;
  localparam int unsigned BYTE_OFFSET_WIDTH = (STRB_WIDTH > 1) ? $clog2(STRB_WIDTH) : 0;

  logic decode_miss;

  apb4_if #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .DATA_WIDTH(DATA_WIDTH)
  ) default_apb (
    .PCLK(PCLK),
    .PRESETn(PRESETn)
  );

  apb4_addr_decoder #(
    .ADDR_WIDTH(ADDR_WIDTH),
    .NUM_SLAVES(NUM_SLAVES),
    .SLAVE_BASE_ADDR(SLAVE_BASE_ADDR),
    .SLAVE_ADDR_MASK(SLAVE_ADDR_MASK)
  ) u_apb4_addr_decoder (
    .paddr_i(s_paddr_i),
    .psel_i(s_psel_i && PRESETn),
    .local_addr_o(m_paddr_o),
    .slave_psel_o(m_psel_o),
    .decode_miss_o(decode_miss)
  );

  // APB request fields other than PSEL are common to every downstream port.
  // A non-selected Completer ignores these values by protocol definition.
  always_comb begin
    for (int unsigned slave = 0; slave < NUM_SLAVES; slave++) begin
      m_penable_o[slave] = s_penable_i;
      m_pwrite_o[slave] = s_pwrite_i;
      m_pwdata_o[slave] = s_pwdata_i;
      m_pstrb_o[slave] = s_pstrb_i;
      m_pprot_o[slave] = s_pprot_i;
    end
  end

  assign default_apb.PADDR = s_paddr_i;
  assign default_apb.PSEL = decode_miss;
  assign default_apb.PENABLE = s_penable_i;
  assign default_apb.PWRITE = s_pwrite_i;
  assign default_apb.PWDATA = s_pwdata_i;
  assign default_apb.PSTRB = s_pstrb_i;
  assign default_apb.PPROT = s_pprot_i;

  apb4_default_responder u_apb4_default_responder (
    .apb(default_apb)
  );

  // The interconnect is transparent during Access. The OR mux is valid
  // because the decoder guarantees one-hot-or-zero selection for a legal map.
  always_comb begin
    s_pready_o = 1'b1;
    s_prdata_o = '0;
    s_pslverr_o = 1'b0;

    if (PRESETn && s_psel_i && s_penable_i) begin
      if (decode_miss) begin
        s_pready_o = default_apb.PREADY;
        s_prdata_o = default_apb.PRDATA;
        s_pslverr_o = default_apb.PSLVERR;
      end
      else begin
        s_pready_o = 1'b0;

        for (int unsigned slave = 0; slave < NUM_SLAVES; slave++) begin
          s_pready_o = s_pready_o | (m_psel_o[slave] & m_pready_i[slave]);
          s_pslverr_o = s_pslverr_o | (m_psel_o[slave] & m_pready_i[slave] & m_pslverr_i[slave]);

          if (!s_pwrite_i && m_psel_o[slave] && m_pready_i[slave] && !m_pslverr_i[slave]) begin
            s_prdata_o = s_prdata_o | m_prdata_i[slave];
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

    if (NUM_SLAVES == 0) begin
      $fatal(1, "NUM_SLAVES must be at least one");
    end
  end

endmodule : apb4_interconnect

`default_nettype wire
