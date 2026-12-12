`default_nettype none

package apb4_pkg;

  // PWRITE encoding.
  typedef enum logic {
    APB4_READ = 1'b0,
    APB4_WRITE = 1'b1
  } apb4_direction_e;

  // PSLVERR encoding in the completing Access cycle.
  typedef enum logic {
    APB4_RESP_OKAY = 1'b0,
    APB4_RESP_ERROR = 1'b1
  } apb4_response_e;

  // Packed field order maps directly to PPROT[2:0].  A cleared field selects
  // data, Secure, or normal access respectively.
  typedef struct packed {
    logic instruction;  // PPROT[2]: data (0) or instruction (1)
    logic non_secure;   // PPROT[1]: Secure (0) or Non-secure (1)
    logic privileged;   // PPROT[0]: normal (0) or privileged (1)
  } apb4_prot_t;

endpackage : apb4_pkg

`default_nettype wire
