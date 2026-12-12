`default_nettype none

module timer_core #(
  parameter int unsigned DATA_WIDTH = 32,
  parameter logic [DATA_WIDTH-1:0] VALUE_RESET = '0
) (
  input wire logic clk,
  input wire logic rst_n,
  input wire logic timer_enable_i,
  input wire logic [2:0] timer_prescaler_i,
  input wire logic [DATA_WIDTH-1:0] timer_compare_i,
  input wire logic [1:0] timer_irq_status_i,
  input wire logic [1:0] timer_irq_enable_i,
  input wire logic timer_value_load_i,
  input wire logic [DATA_WIDTH-1:0] timer_value_load_data_i,
  input wire logic timer_restart_i,
  output logic [DATA_WIDTH-1:0] timer_value_o,
  output logic timer_compare_event_o,
  output logic timer_overflow_event_o,
  output logic [1:0] timer_irq_o
);

  logic [DATA_WIDTH-1:0] timer_value_q;
  logic [DATA_WIDTH-1:0] timer_value_d;
  logic [DATA_WIDTH-1:0] timer_value_increment;
  logic [2:0] prescaler_count_q;
  logic [2:0] prescaler_count_d;
  logic timer_tick;
  logic timer_compare_enabled;

  // A prescaler value of zero selects one timer tick per PCLK cycle. Non-zero
  // values divide the clock-enable rate by prescaler+1 without generating a
  // derived clock.
  assign timer_tick = rst_n && timer_enable_i && ((timer_prescaler_i == 3'd0) || (prescaler_count_q >= timer_prescaler_i));
  assign timer_value_increment = timer_value_q + DATA_WIDTH'(1);
  assign timer_compare_enabled = (timer_compare_i != '0);

  assign timer_compare_event_o = timer_tick && timer_compare_enabled && (timer_value_increment == timer_compare_i);
  assign timer_overflow_event_o = timer_tick && (&timer_value_q);

  always_comb begin
    timer_value_d = timer_value_q;
    prescaler_count_d = prescaler_count_q;

    // Software counter load has priority over restart and normal timer events.
    // Compare/overflow events restart the counter after the event is reported.
    if (timer_value_load_i) begin
      timer_value_d = timer_value_load_data_i;
    end
    else if (timer_restart_i || timer_compare_event_o || timer_overflow_event_o) begin
      timer_value_d = '0;
    end
    else if (timer_tick) begin
      timer_value_d = timer_value_increment;
    end

    if (!timer_enable_i || (timer_prescaler_i == 3'd0) || (prescaler_count_q >= timer_prescaler_i)) begin
      prescaler_count_d = '0;
    end
    else begin
      prescaler_count_d = prescaler_count_q + 1'b1;
    end
  end

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      timer_value_q <= VALUE_RESET;
      prescaler_count_q <= '0;
    end
    else begin
      timer_value_q <= timer_value_d;
      prescaler_count_q <= prescaler_count_d;
    end
  end

  assign timer_value_o = timer_value_q;
  assign timer_irq_o = rst_n ? (timer_irq_status_i & timer_irq_enable_i) : '0;

  initial begin : validate_parameters
    if (!(DATA_WIDTH == 8 || DATA_WIDTH == 16 || DATA_WIDTH == 32)) begin
      $fatal(1, "DATA_WIDTH must be 8, 16, or 32 bits");
    end
  end

endmodule : timer_core

`default_nettype wire
