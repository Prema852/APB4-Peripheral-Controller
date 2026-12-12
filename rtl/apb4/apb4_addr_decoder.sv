`default_nettype none

module apb4_addr_decoder #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned NUM_SLAVES = 1,
  parameter logic [ADDR_WIDTH-1:0] SLAVE_BASE_ADDR [NUM_SLAVES] = '{default: '0},
  parameter logic [ADDR_WIDTH-1:0] SLAVE_ADDR_MASK [NUM_SLAVES] = '{default: '0}
) (
  input wire logic [ADDR_WIDTH-1:0] paddr_i,
  input wire logic psel_i,
  output logic [NUM_SLAVES-1:0][ADDR_WIDTH-1:0] local_addr_o,
  output logic [NUM_SLAVES-1:0] slave_psel_o,
  output logic decode_miss_o
);

  logic [NUM_SLAVES-1:0] addr_hit;

  function automatic logic mask_is_contiguous(
    input logic [ADDR_WIDTH-1:0] mask
  );
    logic [ADDR_WIDTH-1:0] inverted_mask;

    begin
      // A valid high-bit mask becomes a contiguous string of low-order ones
      // when inverted. This also accepts all-zero and all-one masks.
      inverted_mask = ~mask;
      mask_is_contiguous = ((inverted_mask & (inverted_mask + ADDR_WIDTH'(1))) == '0);
    end
  endfunction

  // Decode every region independently. Legal configurations cannot generate
  // more than one hit, so selection has no priority dependency.
  always_comb begin
    addr_hit = '0;
    local_addr_o = '0;
    slave_psel_o = '0;

    for (int unsigned slave = 0; slave < NUM_SLAVES; slave++) begin
      addr_hit[slave] = ((paddr_i & SLAVE_ADDR_MASK[slave]) == (SLAVE_BASE_ADDR[slave] & SLAVE_ADDR_MASK[slave]));
      local_addr_o[slave] = paddr_i - SLAVE_BASE_ADDR[slave];
      slave_psel_o[slave] = psel_i && addr_hit[slave];
    end

    decode_miss_o = psel_i && !(|addr_hit);
  end

  initial begin : validate_parameters
    if (ADDR_WIDTH == 0 || ADDR_WIDTH > 32) begin
      $fatal(1, "ADDR_WIDTH must be between 1 and 32 bits");
    end

    if (NUM_SLAVES == 0) begin
      $fatal(1, "NUM_SLAVES must be at least one");
    end

    for (int unsigned slave = 0; slave < NUM_SLAVES; slave++) begin
      if (!mask_is_contiguous(SLAVE_ADDR_MASK[slave])) begin
        $fatal(1, "SLAVE_ADDR_MASK[%0d] must be a contiguous high-bit mask", slave);
      end

      if ((SLAVE_BASE_ADDR[slave] & ~SLAVE_ADDR_MASK[slave]) != '0) begin
        $fatal(1, "SLAVE_BASE_ADDR[%0d] must be aligned to its address mask", slave);
      end
    end

    for (int unsigned first = 0; first < NUM_SLAVES; first++) begin
      for (int unsigned second = first + 1; second < NUM_SLAVES; second++) begin
        if ((((SLAVE_BASE_ADDR[first] ^ SLAVE_BASE_ADDR[second]) & (SLAVE_ADDR_MASK[first] & SLAVE_ADDR_MASK[second])) == '0)) begin
          $fatal(1, "Address regions %0d and %0d must not overlap", first, second);
        end
      end
    end
  end

endmodule : apb4_addr_decoder

`default_nettype wire
