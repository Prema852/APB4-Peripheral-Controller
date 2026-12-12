`default_nettype none

package csr_pkg;

  // The framework intentionally supports APB data widths up to 32 bits.  The
  // utility types below provide one common representation for package helper
  // functions; parameterized interfaces and register blocks may use only the
  // least-significant DATA_WIDTH bits.
  localparam int unsigned CSR_MAX_DATA_WIDTH = 32;
  localparam int unsigned CSR_MAX_STRB_WIDTH = CSR_MAX_DATA_WIDTH / 8;

  typedef logic [CSR_MAX_DATA_WIDTH-1:0] csr_data_t;
  typedef logic [CSR_MAX_STRB_WIDTH-1:0] csr_strb_t;

  // Register and field access policies required by the base framework.
  typedef enum logic [2:0] {
    CSR_ACCESS_RW  = 3'd0,
    CSR_ACCESS_RO  = 3'd1,
    CSR_ACCESS_WO  = 3'd2,
    CSR_ACCESS_W1C = 3'd3,
    CSR_ACCESS_W1S = 3'd4
  } csr_access_e;

  // Expand one write-strobe bit per byte into a bit-level write mask.
  function automatic csr_data_t csr_expand_wstrb(input csr_strb_t wstrb);
    for (int unsigned byte_idx = 0; byte_idx < CSR_MAX_STRB_WIDTH; byte_idx++) begin
      csr_expand_wstrb[(8 * byte_idx) +: 8] = {8{wstrb[byte_idx]}};
    end
  endfunction

  // Apply a sparse software write to an RW field or register.
  function automatic csr_data_t csr_apply_rw(
    input csr_data_t current_value,
    input csr_data_t write_data,
    input csr_data_t write_mask
  );
    csr_apply_rw = (current_value & ~write_mask) | (write_data & write_mask);
  endfunction

  // Clear only strobed bits written as one.
  function automatic csr_data_t csr_apply_w1c(
    input csr_data_t current_value,
    input csr_data_t write_data,
    input csr_data_t write_mask
  );
    csr_apply_w1c = current_value & ~(write_data & write_mask);
  endfunction

  // Set only strobed bits written as one.
  function automatic csr_data_t csr_apply_w1s(
    input csr_data_t current_value,
    input csr_data_t write_data,
    input csr_data_t write_mask
  );
    csr_apply_w1s = current_value | (write_data & write_mask);
  endfunction

endpackage : csr_pkg

`default_nettype wire
