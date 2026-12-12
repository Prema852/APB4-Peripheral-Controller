`default_nettype none

module gpio_core #(
  parameter int unsigned WIDTH = 8
) (
  input wire logic [WIDTH-1:0] gpio_dir_i,
  input wire logic [WIDTH-1:0] gpio_out_i,
  input wire logic [WIDTH-1:0] gpio_pin_i,
  input wire logic clk,
  input wire logic rst_n,
  output logic [WIDTH-1:0] gpio_in_o,
  output logic [WIDTH-1:0] pin_data_o,
  output logic [WIDTH-1:0] pin_oe_o
);

  // GPIO pins are independent asynchronous level inputs. Each bit uses the
  // same two-flop synchronization structure before software can observe it.
  (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] gpio_meta_q;
  (* ASYNC_REG = "TRUE" *) logic [WIDTH-1:0] gpio_sync_q;

  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      gpio_meta_q <= '0;
      gpio_sync_q <= '0;
    end
    else begin
      gpio_meta_q <= gpio_pin_i;
      gpio_sync_q <= gpio_meta_q;
    end
  end

  assign gpio_in_o = gpio_sync_q;
  assign pin_data_o = gpio_out_i;
  assign pin_oe_o = gpio_dir_i;

  initial begin : validate_parameters
    if (WIDTH == 0 || WIDTH > 32) begin
      $fatal(1, "WIDTH must be between 1 and 32");
    end
  end

endmodule : gpio_core

`default_nettype wire
