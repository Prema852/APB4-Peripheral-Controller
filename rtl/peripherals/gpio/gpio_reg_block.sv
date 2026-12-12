`default_nettype none

module gpio_reg_block #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32,
  parameter int unsigned GPIO_WIDTH = 8,
  parameter bit ERROR_ON_RO_WRITE = 1'b0
) (
  csr_if.register_block csr,
  input wire logic [GPIO_WIDTH-1:0] gpio_in_i,
  output logic [GPIO_WIDTH-1:0] gpio_dir_o,
  output logic [GPIO_WIDTH-1:0] gpio_out_o
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;

  localparam logic [ADDR_WIDTH-1:0] GPIO_DIR_ADDR =  ADDR_WIDTH'(gpio_reg_pkg::GPIO_DIR_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] GPIO_OUT_ADDR = ADDR_WIDTH'(gpio_reg_pkg::GPIO_OUT_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] GPIO_IN_ADDR = ADDR_WIDTH'(gpio_reg_pkg::GPIO_IN_OFFSET);

  logic [GPIO_WIDTH-1:0] gpio_dir_q;
  logic [GPIO_WIDTH-1:0] gpio_out_q;

  logic address_valid;
  csr_pkg::csr_access_e selected_access;
  logic [DATA_WIDTH-1:0] decoded_rdata;
  csr_pkg::csr_data_t gpio_dir_write_value;
  csr_pkg::csr_data_t gpio_out_write_value;
  csr_pkg::csr_data_t write_mask;

  assign write_mask = csr_pkg::csr_expand_wstrb(
      csr_pkg::csr_strb_t'(csr.req_wstrb));

  assign gpio_dir_write_value = csr_pkg::csr_apply_rw(
      csr_pkg::csr_data_t'(gpio_dir_q),
      csr_pkg::csr_data_t'(csr.req_wdata),
      write_mask);

  assign gpio_out_write_value = csr_pkg::csr_apply_rw(
      csr_pkg::csr_data_t'(gpio_out_q),
      csr_pkg::csr_data_t'(csr.req_wdata),
      write_mask);

  always_comb begin
    address_valid  = 1'b1;
    selected_access = csr_pkg::CSR_ACCESS_RO;
    decoded_rdata = '0;

    case (csr.req_addr)
      GPIO_DIR_ADDR: begin
        selected_access = gpio_reg_pkg::GPIO_DIR_ACCESS;
        decoded_rdata[GPIO_WIDTH-1:0] = gpio_dir_q;
      end

      GPIO_OUT_ADDR: begin
        selected_access = gpio_reg_pkg::GPIO_OUT_ACCESS;
        decoded_rdata[GPIO_WIDTH-1:0] = gpio_out_q;
      end

      GPIO_IN_ADDR: begin
        selected_access = gpio_reg_pkg::GPIO_IN_ACCESS;
        decoded_rdata[GPIO_WIDTH-1:0] = gpio_in_i;
      end

      default: begin
        address_valid = 1'b0;
      end
    endcase
  end

  // This endpoint is always ready.  It reports holes as errors and optionally
  // reports writes to the read-only GPIO_IN register as errors.
  always_comb begin
    csr.rsp_ready = 1'b1;
    csr.rsp_rdata = '0;
    csr.rsp_error = 1'b0;

    if (csr.req_valid) begin
      if (!address_valid) begin
        csr.rsp_error = 1'b1;
      end
      else if (csr.req_write && selected_access == csr_pkg::CSR_ACCESS_RO && ERROR_ON_RO_WRITE) begin
        csr.rsp_error = 1'b1;
      end
      else if (!csr.req_write) begin
        csr.rsp_rdata = decoded_rdata;
      end
    end
  end

  always_ff @(posedge csr.clk or negedge csr.rst_n) begin
    if (!csr.rst_n) begin
      gpio_dir_q <= gpio_reg_pkg::GPIO_DIR_RESET[GPIO_WIDTH-1:0];
      gpio_out_q <= gpio_reg_pkg::GPIO_OUT_RESET[GPIO_WIDTH-1:0];
    end
    else if (csr.wr_en) begin
      case (csr.req_addr)
        GPIO_DIR_ADDR: gpio_dir_q <= gpio_dir_write_value[GPIO_WIDTH-1:0];
        GPIO_OUT_ADDR: gpio_out_q <= gpio_out_write_value[GPIO_WIDTH-1:0];
        default: ;
      endcase
    end
  end

  assign gpio_dir_o = gpio_dir_q;
  assign gpio_out_o = gpio_out_q;

  initial begin : validate_parameters
    if (ADDR_WIDTH == 0 || ADDR_WIDTH > 32) begin
      $fatal(1, "ADDR_WIDTH must be between 1 and 32 bits");
    end

    if (ADDR_WIDTH < gpio_reg_pkg::GPIO_MIN_ADDR_WIDTH) begin
      $fatal(1, "ADDR_WIDTH is too small for the GPIO register map");
    end

    if (!(DATA_WIDTH == 8 || DATA_WIDTH == 16 || DATA_WIDTH == 32)) begin
      $fatal(1, "DATA_WIDTH must be 8, 16, or 32 bits");
    end

    if (GPIO_WIDTH == 0 || GPIO_WIDTH > DATA_WIDTH) begin
      $fatal(1, "GPIO_WIDTH must be between 1 and DATA_WIDTH");
    end

    if ($bits(csr.req_addr) != ADDR_WIDTH) begin
      $fatal(1, "CSR and GPIO register-block address widths must match");
    end

    if ($bits(csr.req_wdata) != DATA_WIDTH || $bits(csr.rsp_rdata) != DATA_WIDTH || $bits(csr.req_wstrb) != STRB_WIDTH) begin
      $fatal(1, "CSR and GPIO register-block data widths must match");
    end
  end

endmodule : gpio_reg_block

`default_nettype wire
