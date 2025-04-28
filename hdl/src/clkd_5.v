module clkd_5(
    input clk_in,
    input rstn,
    output clk_out
);

CLKDIV clkdiv_inst (
    .CLKOUT(clk_out),
    .HCLKIN(clk_in),
    .RESETN(rstn),
    .CALIB(1'b0)
);

defparam clkdiv_inst.DIV_MODE = "5";
defparam clkdiv_inst.GSREN = "false";

endmodule
