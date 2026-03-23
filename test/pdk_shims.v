`default_nettype none
`timescale 1ns / 1ps

// Simulation shim for PDK-only delay gate used by the DUT.
// This file is included only for RTL tests (see test/Makefile).
module sg13g2_dlygate4sd3_1 (
    input  wire A,
    output wire X
);
  // Approximate timing behavior for RTL simulation.
  buf #(5) delay_buf(X, A);
endmodule
