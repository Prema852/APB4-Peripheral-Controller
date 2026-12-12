`default_nettype none

module timer_reg_block #(
  parameter int unsigned ADDR_WIDTH = 12,
  parameter int unsigned DATA_WIDTH = 32
) (
  csr_if.register_block csr,
  input wire logic [DATA_WIDTH-1:0] timer_value_i,
  input wire logic timer_compare_event_i,
  input wire logic timer_overflow_event_i,
  output logic timer_enable_o,
  output logic [2:0] timer_prescaler_o,
  output logic [DATA_WIDTH-1:0] timer_compare_o,
  output logic [1:0] timer_irq_status_o,
  output logic [1:0] timer_irq_enable_o,
  output logic timer_value_load_o,
  output logic [DATA_WIDTH-1:0] timer_value_load_data_o,
  output logic timer_restart_o
);

  localparam int unsigned STRB_WIDTH = DATA_WIDTH / 8;

  localparam logic [ADDR_WIDTH-1:0] TIMER_VALUE_ADDR = ADDR_WIDTH'(timer_reg_pkg::TIMER_VALUE_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] TIMER_CTRL_ADDR = ADDR_WIDTH'(timer_reg_pkg::TIMER_CTRL_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] TIMER_COMPARE_ADDR = ADDR_WIDTH'(timer_reg_pkg::TIMER_COMPARE_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] TIMER_STATUS_ADDR = ADDR_WIDTH'(timer_reg_pkg::TIMER_STATUS_OFFSET);
  localparam logic [ADDR_WIDTH-1:0] TIMER_IRQ_ENABLE_ADDR = ADDR_WIDTH'(timer_reg_pkg::TIMER_IRQ_ENABLE_OFFSET);

  logic [3:0] timer_ctrl_q;
  logic [DATA_WIDTH-1:0] timer_compare_q;
  logic [1:0] timer_irq_status_q;
  logic [1:0] timer_irq_status_d;
  logic [1:0] timer_irq_enable_q;

  logic address_valid;
  csr_pkg::csr_access_e selected_access;
  logic [DATA_WIDTH-1:0] decoded_rdata;
  logic write_has_strobe;
  csr_pkg::csr_data_t write_mask;
  csr_pkg::csr_data_t timer_value_write_value;
  csr_pkg::csr_data_t timer_ctrl_write_value;
  csr_pkg::csr_data_t timer_compare_write_value;
  csr_pkg::csr_data_t timer_status_write_value;
  csr_pkg::csr_data_t timer_irq_enable_write_value;

  assign write_has_strobe = |csr.req_wstrb;
  assign write_mask = csr_pkg::csr_expand_wstrb(csr_pkg::csr_strb_t'(csr.req_wstrb));

  assign timer_value_write_value = csr_pkg::csr_apply_rw(csr_pkg::csr_data_t'(timer_value_i), csr_pkg::csr_data_t'(csr.req_wdata), write_mask);

  assign timer_ctrl_write_value = csr_pkg::csr_apply_rw(csr_pkg::csr_data_t'(timer_ctrl_q), csr_pkg::csr_data_t'(csr.req_wdata), write_mask) & timer_reg_pkg::TIMER_CTRL_IMPLEMENTED_MASK;

  assign timer_compare_write_value = csr_pkg::csr_apply_rw(csr_pkg::csr_data_t'(timer_compare_q), csr_pkg::csr_data_t'(csr.req_wdata), write_mask);

  assign timer_status_write_value = csr_pkg::csr_apply_w1c(csr_pkg::csr_data_t'(timer_irq_status_q), csr_pkg::csr_data_t'(csr.req_wdata), write_mask) & timer_reg_pkg::TIMER_STATUS_IMPLEMENTED_MASK;

  assign timer_irq_enable_write_value = csr_pkg::csr_apply_rw(csr_pkg::csr_data_t'(timer_irq_enable_q), csr_pkg::csr_data_t'(csr.req_wdata), write_mask) & timer_reg_pkg::TIMER_IRQ_ENABLE_IMPLEMENTED_MASK;

  always_comb begin
    address_valid = 1'b1;
    selected_access = csr_pkg::CSR_ACCESS_RO;
    decoded_rdata = '0;

    case (csr.req_addr)
      TIMER_VALUE_ADDR: begin
        selected_access = timer_reg_pkg::TIMER_VALUE_ACCESS;
        decoded_rdata = timer_value_i;
      end

      TIMER_CTRL_ADDR: begin
        selected_access = timer_reg_pkg::TIMER_CTRL_ACCESS;
        decoded_rdata[3:0] = timer_ctrl_q;
      end

      TIMER_COMPARE_ADDR: begin
        selected_access = timer_reg_pkg::TIMER_COMPARE_ACCESS;
        decoded_rdata = timer_compare_q;
      end

      TIMER_STATUS_ADDR: begin
        selected_access = timer_reg_pkg::TIMER_STATUS_ACCESS;
        decoded_rdata[1:0] = timer_irq_status_q;
      end

      TIMER_IRQ_ENABLE_ADDR: begin
        selected_access = timer_reg_pkg::TIMER_IRQ_ENABLE_ACCESS;
        decoded_rdata[1:0] = timer_irq_enable_q;
      end

      default: begin
        address_valid = 1'b0;
      end
    endcase
  end

  // This endpoint has no endpoint-added wait states. Register holes terminate
  // with an error, zero read data, and no completion-qualified side effect.
  always_comb begin
    csr.rsp_ready = 1'b1;
    csr.rsp_rdata = '0;
    csr.rsp_error = 1'b0;

    if (csr.req_valid) begin
      if (!address_valid) begin
        csr.rsp_error = 1'b1;
      end
      else if (!csr.req_write) begin
        csr.rsp_rdata = decoded_rdata;
      end
    end
  end

  // Writes to TIMER_VALUE load the counter in the Functional Core. Writes to
  // TIMER_COMPARE preserve the existing timer behavior by restarting it from
  // zero. A zero-strobe write is a successful no-operation for both commands.
  assign timer_value_load_o = csr.rst_n && csr.wr_en && write_has_strobe && (csr.req_addr == TIMER_VALUE_ADDR);
  assign timer_value_load_data_o = timer_value_load_o ? timer_value_write_value[DATA_WIDTH-1:0] : '0;
  assign timer_restart_o = csr.rst_n && csr.wr_en && write_has_strobe && (csr.req_addr == TIMER_COMPARE_ADDR);

  // Hardware event set wins over a simultaneous software W1C clear so an
  // interrupt event cannot be lost at the CSR completion edge.
  always_comb begin
    timer_irq_status_d = timer_irq_status_q;

    if (csr.wr_en && (selected_access == csr_pkg::CSR_ACCESS_W1C)) begin
      timer_irq_status_d = timer_status_write_value[1:0];
    end

    if (timer_compare_event_i) begin
      timer_irq_status_d[timer_reg_pkg::TIMER_STATUS_COMPARE_BIT] = 1'b1;
    end

    if (timer_overflow_event_i) begin
      timer_irq_status_d[timer_reg_pkg::TIMER_STATUS_OVERFLOW_BIT] = 1'b1;
    end
  end

  always_ff @(posedge csr.clk or negedge csr.rst_n) begin
    if (!csr.rst_n) begin
      timer_ctrl_q <= timer_reg_pkg::TIMER_CTRL_RESET[3:0];
      timer_compare_q <= timer_reg_pkg::TIMER_COMPARE_RESET[DATA_WIDTH-1:0];
      timer_irq_status_q <= timer_reg_pkg::TIMER_STATUS_RESET[1:0];
      timer_irq_enable_q <= timer_reg_pkg::TIMER_IRQ_ENABLE_RESET[1:0];
    end
    else begin
      timer_irq_status_q <= timer_irq_status_d;

      if (csr.wr_en) begin
        case (csr.req_addr)
          TIMER_CTRL_ADDR: begin
            timer_ctrl_q <= timer_ctrl_write_value[3:0];
          end

          TIMER_COMPARE_ADDR: begin
            timer_compare_q <= timer_compare_write_value[DATA_WIDTH-1:0];
          end

          TIMER_IRQ_ENABLE_ADDR: begin
            timer_irq_enable_q <= timer_irq_enable_write_value[1:0];
          end

          default: ;
        endcase
      end
    end
  end

  assign timer_enable_o = timer_ctrl_q[timer_reg_pkg::TIMER_CTRL_ENABLE_BIT];
  assign timer_prescaler_o = timer_ctrl_q[timer_reg_pkg::TIMER_CTRL_PRESCALER_LSB +: timer_reg_pkg::TIMER_CTRL_PRESCALER_WIDTH];
  assign timer_compare_o = timer_compare_q;
  assign timer_irq_status_o = timer_irq_status_q;
  assign timer_irq_enable_o = timer_irq_enable_q;

  initial begin : validate_parameters
    if (ADDR_WIDTH == 0 || ADDR_WIDTH > 32) begin
      $fatal(1, "ADDR_WIDTH must be between 1 and 32 bits");
    end

    if (ADDR_WIDTH < timer_reg_pkg::TIMER_MIN_ADDR_WIDTH) begin
      $fatal(1, "ADDR_WIDTH is too small for the timer register map");
    end

    if (!(DATA_WIDTH == 8 || DATA_WIDTH == 16 || DATA_WIDTH == 32)) begin
      $fatal(1, "DATA_WIDTH must be 8, 16, or 32 bits");
    end

    if ($bits(csr.req_addr) != ADDR_WIDTH) begin
      $fatal(1, "CSR and timer register-block address widths must match");
    end

    if ($bits(csr.req_wdata) != DATA_WIDTH || $bits(csr.rsp_rdata) != DATA_WIDTH || $bits(csr.req_wstrb) != STRB_WIDTH) begin
      $fatal(1, "CSR and timer register-block data widths must match");
    end
  end

endmodule : timer_reg_block

`default_nettype wire
