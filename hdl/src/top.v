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
    output tmds_d2_n,

    /* GameBoy LCD data */
    input [1:0] gb_data,
    input gb_clk,
    input gb_hsync,
    input gb_vsync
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

    // one cycle delayed versions of the above signals
    reg blank_r;
    reg hsync_r;
    reg vsync_r;

    reg[7:0] r_data_r;
    reg[7:0] g_data_r;
    reg[7:0] b_data_r;

    simple_hdmi hdmi(
        .clk_tmds_ddr(clk_serdes),
        .clk_pixel(clk_pixel),
        .rstn(master_rstn),

        .r_data(r_data_r),
        .g_data(g_data_r),
        .b_data(b_data_r),

        .blank(blank_r),
        .hsync(hsync_r),
        .vsync(vsync_r),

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

    localparam GB_X = 160;
    localparam GB_Y = 144;

    localparam GB_DIV = 5;
    localparam HORIZ_PAD = (X_VIS - GB_X * GB_DIV) / 2;

    reg[10:0] out_pixel_x = 0;
    reg[10:0] out_pixel_y = 0;

    reg[14:0] vid_addr_y = 0;
    reg[14:0] vid_addr = 0;
    reg[2:0] vid_addr_div_x = 0;
    reg[2:0] vid_addr_div_y = 0;

    /* CDC synchronized GB video memory pointer */
    reg[1:0] gb_mem_pointer_s;

    /* Temporary register for video data lookup */
    reg[3:0] vid_result;

    /* Temporary registers for RGB data */
    reg[7:0] r_result;
    reg[7:0] g_result;
    reg[7:0] b_result;

    /* Display a small indicator in the top left */
    /*
     * #######    ####    ####    ######       #####     ##     ##  #######    ####     ###   #### 
     * #########  #####  #####   ########     ##   ##    ##     ##  #########  #####  #####    ##  
     * ##     ##  ##  ####  ##  ##            ##   ##    ##     ##  ##     ##  ##  ####  ##    ##
     * ##     ##  ##   ##   ##  ##   #####       ###     #########  ##     ##  ##   ##   ##    ##     ###     #
     * ##     ##  ##        ##  ##   #####      ##       #########  ##     ##  ##        ##    ##    #   #   ##
     * ##     ##  ##        ##  ##      ##     ##        ##     ##  ##     ##  ##        ##    ##    #   #    #
     * #########  ##        ##   ########     #######    ##     ##  #########  ##        ##    ##    #   #    #
     * #######    ##        ##    ######      #######    ##     ##  #######    ##        ##   ####    ###  # ###
     */
    reg[0:127] logo[0:7];
    initial begin
        logo[0] <= 128'b111111100001111000011110000111111000000011111000001100000110011111110000111100000111000111100000000000000;
        logo[1] <= 128'b111111111001111100111110001111111100000110001100001100000110011111111100111110011111000011000000000000000;
        logo[2] <= 128'b110000011001100111100110011000000000000110001100001100000110011000001100110011110011000011000000000000000;
        logo[3] <= 128'b110000011001100011000110011000111110000000111000001111111110011000001100110001100011000011000001110000010;
        logo[4] <= 128'b110000011001100000000110011000111110000001100000001111111110011000001100110000000011000011000010001000110;
        logo[5] <= 128'b110000011001100000000110011000000110000011000000001100000110011000001100110000000011000011000010001000010;
        logo[6] <= 128'b111111111001100000000110001111111100000111111100001100000110011111111100110000000011000011000010001000010;
        logo[7] <= 128'b111111100001100000000110000111111000000111111100001100000110011111110000110000000011000111100001110010111;
    end

    /* Pixel lookup value of the logo */
    reg logo_lookup;

    /* Video generation from frame buffer */
    always @(posedge clk_pixel) begin
        if (!master_rstn) begin
            out_pixel_x <= 0;
            out_pixel_y <= 0;
            vid_addr_y <= 0;
            vid_addr <= 0;
            vid_addr_div_x <= 0;
            vid_addr_div_y <= 0;
            gb_mem_pointer_s <= 0;
        end else begin
            if (out_pixel_x < X_TOTAL - 1) begin
                out_pixel_x <= out_pixel_x + 11'd1;
            end else begin
                out_pixel_x <= 0;
                if (out_pixel_y < Y_TOTAL - 1) begin
                    out_pixel_y <= out_pixel_y + 11'd1;
                end else begin
                    out_pixel_y <= 0;

                    gb_mem_pointer_s <= gb_mem_pointer;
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

            if (out_pixel_x >= HORIZ_PAD && out_pixel_x < X_VIS - HORIZ_PAD) begin
                if (vid_addr_div_x < GB_DIV - 1) begin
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
                end else if (vid_addr_div_y < GB_DIV - 1) begin
                    vid_addr_div_y <= vid_addr_div_y + 3'd1;
                    vid_addr <= vid_addr_y;
                end else begin
                    vid_addr_div_y <= 0;
                    vid_addr_y <= vid_addr_y + GB_X;
                    vid_addr <= vid_addr_y + GB_X;
                end
            end

            // read from the last written buffer
            case (gb_mem_pointer_s)
                0: begin
                    vid_result = ~gb_vid_mem_3[vid_addr];
                end
                1: begin
                    vid_result = ~gb_vid_mem_0[vid_addr];
                end
                3: begin
                    vid_result = ~gb_vid_mem_1[vid_addr];
                end
                default: begin
                    // should never happen
                    vid_result = 4'b0000;
                end
            endcase

            /* Calculate the RGB value of this pixel */

            // Default background color
            r_result = 8'd64;
            g_result = 8'd64;
            b_result = 8'd64;

            // GB video area
            if (out_pixel_x >= HORIZ_PAD && out_pixel_x < X_VIS - HORIZ_PAD) begin
                r_result = {vid_result, 4'b0000};
                g_result = {vid_result, 4'b0000};
                b_result = {vid_result, 4'b0000};
            end

            // Top left logo area
            if (out_pixel_x < 128 && out_pixel_y < 8) begin
                /* Calculate logo lookup value, with logo tiled all over the screen */
                logo_lookup = logo[out_pixel_y % 8][127 - (out_pixel_x % 128)];

                r_result = logo_lookup ? 8'd255 : 8'd64;
                g_result = logo_lookup ? 8'd255 : 8'd64;
                b_result = logo_lookup ? 8'd255 : 8'd64;
            end

            r_data_r <= r_result;
            g_data_r <= g_result;
            b_data_r <= b_result;

            blank_r <= blank;
            hsync_r <= hsync;
            vsync_r <= vsync;
        end
    end

    assign led[5:0] = {master_rstn, pll_locked, 3'b000};


    /* GameBoy LCD data decoding */

    /* Metastability synchronization */
    reg gb_clk_s;
    reg [1:0] gb_data_s;
    reg gb_hsync_s;
    reg gb_vsync_s;

    /* Edge detection registers */
    reg gb_clk_s_prev;
    reg gb_hsync_s_prev;
    reg gb_vsync_s_prev;

    /* GB video data buffers */
    reg[3:0] gb_vid_mem_0[23039:0];
    reg[3:0] gb_vid_mem_1[23039:0];
    reg[3:0] gb_vid_mem_3[23039:0];

    /* Which of the above buffers is currently being written to. Gray coded, 3 values: 0, 1, 3 */
    reg[1:0] gb_mem_pointer;

    /* Next video memory address to write to */
    reg [14:0] gb_vid_addr;

    always @(posedge clk_27) begin
        if (!master_rstn) begin
            gb_clk_s <= 0;
            gb_data_s <= 0;
            gb_hsync_s <= 0;
            gb_vsync_s <= 0;

            gb_clk_s_prev <= 0;
            gb_hsync_s_prev <= 0;
            gb_vsync_s_prev <= 0;

            gb_vid_addr <= 0;
            gb_mem_pointer <= 0;
        end else begin
            gb_clk_s <= gb_clk;
            gb_data_s <= gb_data;
            gb_hsync_s <= gb_hsync;
            gb_vsync_s <= gb_vsync;

            gb_clk_s_prev <= gb_clk_s;
            gb_hsync_s_prev <= gb_hsync_s;
            gb_vsync_s_prev <= gb_vsync_s;

            if ( ((gb_clk_s == 0) && (gb_clk_s_prev == 1) && (gb_hsync_s == 0)) ||
                 ((gb_hsync_s == 0) && (gb_hsync_s_prev == 1)) ) begin
                // falling clock edge or falling hsync edge

                // store new pixel value
                case (gb_mem_pointer)
                    0: begin
                        gb_vid_mem_0[gb_vid_addr] <= {gb_data_s, 2'b00};
                    end
                    1: begin
                        gb_vid_mem_1[gb_vid_addr] <= {gb_data_s, 2'b00};
                    end
                    3: begin
                        gb_vid_mem_3[gb_vid_addr] <= {gb_data_s, 2'b00};
                    end
                    default: begin
                        // should never happen
                    end
                endcase

                if (gb_vid_addr != 23039) begin
                    gb_vid_addr <= gb_vid_addr + 15'd1;
                end
            end

            if ((gb_vsync_s == 1) && (gb_vsync_s_prev == 0)) begin
                // rising vsync edge
                gb_vid_addr <= 0; // reset address on vsync

                // switch to the next buffer (gray coded, three values)
                case (gb_mem_pointer)
                    0: begin
                        gb_mem_pointer <= 1;
                    end
                    1: begin
                        gb_mem_pointer <= 3;
                    end
                    3: begin
                        gb_mem_pointer <= 0;
                    end
                    default: begin
                        gb_mem_pointer <= 0; // should never happen, reset to first buffer
                    end
                endcase
            end
        end
    end
endmodule
