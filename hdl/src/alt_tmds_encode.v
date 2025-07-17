module alt_tmds_encode(
    input clk_pixel,
    input rstn,

    input DE,
    input C0,
    input C1,
    input[7:0] D,

    output[9:0] q_out
);

    slow_tmds_encode tmds (
        .clk(clk_pixel),
        .resetn(rstn),
        .de(DE),
        .ctrl({C1, C0}),
        .din(D),
        .dout(q_out)
    );

endmodule
