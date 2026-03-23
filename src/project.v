/*
 * Copyright (c) 2026 Marco Zollinger
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_mzollin_glitch_detector #(
  parameter integer DELAY_CHAIN_LEN = 59 // 100% clock period for 25MHz clock
) (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

  reg triggered;
  reg [1:0] ff;
  wire glitch, ff_dly;
  wire [DELAY_CHAIN_LEN:0] ff_dly_chain;
  genvar i;

  // Parameterized delay chain to provoke setup / hold margin violations.
  assign ff_dly_chain[0] = ff[1];
  generate
    for (i = 0; i < DELAY_CHAIN_LEN; i = i + 1) begin
      (* keep = "true", dont_touch = "true" *)
      sg13g2_dlygate4sd3_1 delay(.A(ff_dly_chain[i]), .X(ff_dly_chain[i + 1]));
    end
  endgenerate
  assign ff_dly = ff_dly_chain[DELAY_CHAIN_LEN];

  // FF glitch detector
  always @(posedge clk) begin
    if (!rst_n)
      ff <= 0;
    else
      ff <= ~{ff[0], ff_dly};
  end

  // Trigger if FFs differ or test input is activated
  assign glitch = (^ff) | ui_in[0];

  // Detector stays triggered until reset
  always @(posedge clk) begin
    if (!rst_n)
      triggered <= 0;
    else if (glitch)
      triggered <= 1;
  end

  assign uo_out[0] = triggered;
  assign uo_out[7:1] = 0;
  assign uio_out = 0;
  assign uio_oe  = 0;

  wire _unused = &{ena, uio_in[7:0], ui_in[7:1], 1'b0};

endmodule
