/*
 * Copyright (c) 2026 Marco Zollinger
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_mzollin_glitch_detector #(
  parameter integer DELAY_START = 41, // starts with 70% clock period delay
  parameter integer DELAY_STEP  = 6   // increases for every detector up to 140%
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

  // Parallel glitch detectors with chain lengths DELAY_START, +DELAY_STEP, ...
  genvar i;
  generate
    for (i = 0; i < $bits(uo_out); i = i + 1) begin : gd_gen
      glitch_detector #(.DELAY_CHAIN_LEN(DELAY_START + i * DELAY_STEP)) gd (
        .clk(clk), .rst_n(rst_n), .test_in(ui_in[0]), .triggered(uo_out[i])
      );
    end
  endgenerate

  assign uio_out = 0;
  assign uio_oe  = 0;

  wire _unused = &{ena, uio_in[7:0], ui_in[7:1], 1'b0};

endmodule

// Glitch detector with parameterized delay chain length
module glitch_detector #(
  parameter integer DELAY_CHAIN_LEN
) (
    input  wire clk,
    input  wire rst_n,
    input  wire test_in,
    output reg  triggered
);

  reg [1:0] ff;
  wire ff_dly;
  wire [DELAY_CHAIN_LEN:0] ff_dly_chain;
  genvar i;

  // Parameterized delay chain to provoke setup / hold margin violations
  assign ff_dly_chain[0] = ff[1];
  generate
    for (i = 0; i < DELAY_CHAIN_LEN; i = i + 1) begin : delay_chain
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

  // Detector stays triggered until reset
  always @(posedge clk) begin
    if (!rst_n)
      triggered <= 0;
    // Trigger if FFs differ or test input is activated
    else if (((^ff) | test_in))
      triggered <= 1;
  end

endmodule
