`default_nettype none

module apb4_default_responder (
  apb4_if.completer apb
);

  // A decode miss has no endpoint state and therefore never inserts a wait
  // cycle. Read data is deterministically zero for both read and write errors.
  assign apb.PREADY = 1'b1;
  assign apb.PRDATA = '0;

  // Arm IHI 0024E defines PSLVERR as valid only in the final Access cycle.
  // This framework drives it LOW in Idle, Setup, and reset as a stricter policy.
  assign apb.PSLVERR = apb.PRESETn && apb.PSEL && apb.PENABLE && apb.PREADY;

endmodule : apb4_default_responder

`default_nettype wire
