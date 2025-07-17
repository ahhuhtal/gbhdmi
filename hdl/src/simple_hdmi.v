module simple_hdmi(
    input clk_tmds_ddr,
    input clk_pixel,
    input rstn,

    input[7:0] r_data,
    input[7:0] g_data,
    input[7:0] b_data,

    input blank,
    input hsync,
    input vsync,

    output tmds_clk_p,
    output tmds_clk_n,
    output tmds_d0_p,
    output tmds_d0_n,
    output tmds_d1_p,
    output tmds_d1_n,
    output tmds_d2_p,
    output tmds_d2_n
);

    wire[9:0] tmds_d0;
    tmds_encode tmds_0(
        .clk_pixel(clk_pixel),
        .rstn(rstn),
        .DE(!blank),
        .C0(hsync),
        .C1(vsync),
        .D(b_data),
        .q_out(tmds_d0)
    );

    wire[9:0] tmds_d1;
    tmds_encode tmds_1(
        .clk_pixel(clk_pixel),
        .rstn(rstn),
        .DE(!blank),
        .C0(1'b0),
        .C1(1'b0),
        .D(g_data),
        .q_out(tmds_d1)
    );

    wire[9:0] tmds_d2;
    tmds_encode tmds_2(
        .clk_pixel(clk_pixel),
        .rstn(rstn),
        .DE(!blank),
        .C0(1'b0),
        .C1(1'b0),
        .D(r_data),
        .q_out(tmds_d2)
    );

    wire tmds_d0_ser;
    OSER10 tmds_serdes_0 (
        .Q(tmds_d0_ser),
        .D0(tmds_d0[0]),
        .D1(tmds_d0[1]),
        .D2(tmds_d0[2]),
        .D3(tmds_d0[3]),
        .D4(tmds_d0[4]),
        .D5(tmds_d0[5]),
        .D6(tmds_d0[6]),
        .D7(tmds_d0[7]),
        .D8(tmds_d0[8]),
        .D9(tmds_d0[9]),

        .PCLK(clk_pixel),
        .FCLK(clk_tmds_ddr),
        .RESET(!rstn)
    );

    wire tmds_d1_ser;
    OSER10 tmds_serdes_1 (
        .Q(tmds_d1_ser),
        .D0(tmds_d1[0]),
        .D1(tmds_d1[1]),
        .D2(tmds_d1[2]),
        .D3(tmds_d1[3]),
        .D4(tmds_d1[4]),
        .D5(tmds_d1[5]),
        .D6(tmds_d1[6]),
        .D7(tmds_d1[7]),
        .D8(tmds_d1[8]),
        .D9(tmds_d1[9]),

        .PCLK(clk_pixel),
        .FCLK(clk_tmds_ddr),
        .RESET(!rstn)
    );

    wire tmds_d2_ser;
    OSER10 tmds_serdes_2 (
        .Q(tmds_d2_ser),
        .D0(tmds_d2[0]),
        .D1(tmds_d2[1]),
        .D2(tmds_d2[2]),
        .D3(tmds_d2[3]),
        .D4(tmds_d2[4]),
        .D5(tmds_d2[5]),
        .D6(tmds_d2[6]),
        .D7(tmds_d2[7]),
        .D8(tmds_d2[8]),
        .D9(tmds_d2[9]),

        .PCLK(clk_pixel),
        .FCLK(clk_tmds_ddr),
        .RESET(!rstn)
    );


    ELVDS_OBUF tmds_clk_buf (
        .I(clk_pixel),
        .O(tmds_clk_p),
        .OB(tmds_clk_n)
    );

    ELVDS_OBUF tmds_d0_ser_buf (
       .I(tmds_d0_ser),
       .O(tmds_d0_p),
       .OB(tmds_d0_n)
    );

    ELVDS_OBUF tmds_d1_ser_buf (
       .I(tmds_d1_ser),
       .O(tmds_d1_p),
       .OB(tmds_d1_n)
    );

    ELVDS_OBUF tmds_d2_ser_buf (
       .I(tmds_d2_ser),
       .O(tmds_d2_p),
       .OB(tmds_d2_n)
    );

endmodule
