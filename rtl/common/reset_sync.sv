`default_nettype none

module reset_sync (
  input wire logic clk,
  input wire logic async_rst_n,
  output logic sync_rst_n
);

  // Both stages assert LOW directly from the external reset.  De-assertion
  // propagates through the two-flop chain on rising clock edges so only the
  // final stage is used as the internal reset source.
  (* ASYNC_REG = "TRUE" *) logic [1:0] sync_q;

  always_ff @(posedge clk or negedge async_rst_n) begin
    if (!async_rst_n) begin
      sync_q <= 2'b00;
    end
    else begin
      sync_q <= {sync_q[0], 1'b1};
    end
  end

  assign sync_rst_n = sync_q[1];

endmodule : reset_sync

`default_nettype wire
