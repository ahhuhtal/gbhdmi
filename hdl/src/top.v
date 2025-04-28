module top(
    /* on-board clock and reset switch */
    input clk_27,
    input rstn,

    /* LEDs */
    output[5:0] led,

    /* TMDS */
    output tmds_clk_p,
    output tmds_clk_n,
    output tmds_d0_p,
    output tmds_d0_n,
    output tmds_d1_p,
    output tmds_d1_n,
    output tmds_d2_p,
    output tmds_d2_n
);

    wire clk_serdes;
    wire pll_locked;

    pll_serdes pll(
        .clk_27(clk_27),
        .clk_out(clk_serdes),
        .locked(pll_locked)
    );

    wire clk_pixel;

    clkd_5 clkd_5(
        .rstn(pll_locked),
        .clk_in(clk_serdes),
        .clk_out(clk_pixel)
    );

    reg master_rstn;
    reg[3:0] rst_count;

    always @(posedge clk_pixel) begin
        if (!rstn || !pll_locked) begin
            rst_count <= 0;
            master_rstn <= 0;
        end else begin
            if (rst_count < 15) begin
                rst_count <= rst_count + 4'd1;
            end else begin
                master_rstn <= 1;
            end
        end
    end

    reg blank;
    reg hsync;
    reg vsync;

    wire[7:0] r_data;
    wire[7:0] g_data;
    wire[7:0] b_data;

    simple_hdmi hdmi(
        .clk_tmds_ddr(clk_serdes),
        .clk_pixel(clk_pixel),
        .rstn(master_rstn),

        .r_data(r_data),
        .g_data(g_data),
        .b_data(b_data),

        .blank(blank),
        .hsync(hsync),
        .vsync(vsync),

        .tmds_clk_p(tmds_clk_p),
        .tmds_clk_n(tmds_clk_n),
        .tmds_d0_p(tmds_d0_p),
        .tmds_d0_n(tmds_d0_n),
        .tmds_d1_p(tmds_d1_p),
        .tmds_d1_n(tmds_d1_n),
        .tmds_d2_p(tmds_d2_p),
        .tmds_d2_n(tmds_d2_n)
    );

    localparam X_VIS = 1280;
    localparam X_FRONT = 110;
    localparam X_SYNC = 40;
    localparam X_BACK = 220;
    localparam X_TOTAL = X_VIS + X_FRONT + X_SYNC + X_BACK;

    localparam Y_VIS = 720;
    localparam Y_FRONT = 5;
    localparam Y_SYNC = 5;
    localparam Y_BACK = 20;
    localparam Y_TOTAL = Y_VIS + Y_FRONT + Y_SYNC + Y_BACK;

    reg[10:0] out_pixel_x = 0;
    reg[10:0] out_pixel_y = 0;

    reg[14:0] vid_addr_y = 0;
    reg[14:0] vid_addr = 0;
    reg[2:0] vid_addr_div_x = 0;
    reg[2:0] vid_addr_div_y = 0;

    reg[3:0] vidmem[23039:0];

    always @(posedge clk_pixel) begin
        if (!master_rstn) begin
            out_pixel_x <= 0;
            out_pixel_y <= 0;
            vid_addr_y <= 0;
            vid_addr <= 0;
            vid_addr_div_x <= 0;
            vid_addr_div_y <= 0;
        end else begin
            if (out_pixel_x < X_TOTAL - 1) begin
                out_pixel_x <= out_pixel_x + 11'd1;
            end else begin
                out_pixel_x <= 0;
                if (out_pixel_y < Y_TOTAL - 1) begin
                    out_pixel_y <= out_pixel_y + 11'd1;
                end else begin
                    out_pixel_y <= 0;
                end
            end

            blank <= 0;
            if (out_pixel_x >= X_VIS) begin
                blank <= 1;
            end
            if (out_pixel_y >= Y_VIS) begin
                blank <= 1;
            end

            hsync <= 0;
            if (out_pixel_x >= X_VIS + X_FRONT && out_pixel_x < X_VIS + X_FRONT + X_SYNC) begin
                hsync <= 1;
            end

            vsync <= 0;
            if (out_pixel_y >= Y_VIS + Y_FRONT && out_pixel_y < Y_VIS + Y_FRONT + Y_SYNC) begin
                vsync <= 1;
            end

            if (out_pixel_x >= 240 && out_pixel_x < 1040) begin
                if (vid_addr_div_x < 4) begin
                    vid_addr_div_x <= vid_addr_div_x + 3'd1;
                end else begin
                    vid_addr_div_x <= 0;
                    vid_addr <= vid_addr + 15'd1;
                end
            end

            if (out_pixel_x == X_TOTAL - 1) begin
                vid_addr_div_x <= 0;

                if (out_pixel_y == Y_TOTAL - 1) begin
                    vid_addr_div_y <= 0;
                    vid_addr_y <= 0;
                    vid_addr <= 0;
                end else if (vid_addr_div_y < 4) begin
                    vid_addr_div_y <= vid_addr_div_y + 3'd1;
                    vid_addr <= vid_addr_y;
                end else begin
                    vid_addr_div_y <= 0;
                    vid_addr_y <= vid_addr_y + 15'd160;
                    vid_addr <= vid_addr_y + 15'd160;
                end
            end

        end
    end

    assign r_data = {vid_addr[4:0], 3'b000};
    assign g_data = {vid_addr[9:5], 3'b000};
    assign b_data = {vid_addr[14:10], 3'b000};

    assign led[5:0] = {master_rstn, pll_locked, 3'b000};
endmodule
