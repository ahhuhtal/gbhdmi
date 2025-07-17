module tmds_encode(
    input clk_pixel,
    input rstn,

    input DE,
    input C0,
    input C1,
    input[7:0] D,

    output reg[9:0] q_out
);
    function automatic[3:0] N1(
        input[7:0] d
    );
        integer i;

        begin
            N1 = 0;
            for (i = 0; i < 8; i = i + 1) begin
                N1 = N1 + d[i];
            end
        end
    endfunction

    function automatic[3:0] N0(
        input[7:0] d
    );
        integer i;

        begin
            N0 = 0;
            for (i = 0; i < 8; i = i + 1) begin
                N0 = N0 + ~d[i];
            end
        end
    endfunction

    reg DE_m = 1'b0;
    reg C0_m = 1'b0;
    reg C1_m = 1'b0;

    reg[8:0] q_m = 0;
    reg signed[7:0] cnt = 0;

    reg[9:0] q_out_reg = 0;

    /*
     * Helper registers
     */
    reg[8:0] q_m_next = 0;
    reg[3:0] N1_q_m;
    reg signed[4:0] N10_diff_q_m;

    reg[9:0] q_out_next = 0;
    reg signed[7:0] cnt_next = 0;

    always @(posedge clk_pixel or negedge rstn) begin
       if (!rstn) begin
            DE_m <= 0;
            C0_m <= 0;
            C1_m <= 0;
            q_m <= 0;
            cnt <= 0;
            q_out <= 0;
            q_out_reg <= 0;
        end else begin
            if ( (N1(D) > 4) || (N1(D) == 4 & (D[0] == 0)) ) begin
                q_m_next[0] = D[0];
                q_m_next[1] = q_m_next[0] ^~ D[1];
                q_m_next[2] = q_m_next[1] ^~ D[2];
                q_m_next[3] = q_m_next[2] ^~ D[3];
                q_m_next[4] = q_m_next[3] ^~ D[4];
                q_m_next[5] = q_m_next[4] ^~ D[5];
                q_m_next[6] = q_m_next[5] ^~ D[6];
                q_m_next[7] = q_m_next[6] ^~ D[7];
                q_m_next[8] = 1'b0;

                q_m <= q_m_next;
            end else begin
                q_m_next[0] = D[0];
                q_m_next[1] = q_m_next[0] ^ D[1];
                q_m_next[2] = q_m_next[1] ^ D[2];
                q_m_next[3] = q_m_next[2] ^ D[3];
                q_m_next[4] = q_m_next[3] ^ D[4];
                q_m_next[5] = q_m_next[4] ^ D[5];
                q_m_next[6] = q_m_next[5] ^ D[6];
                q_m_next[7] = q_m_next[6] ^ D[7];
                q_m_next[8] = 1'b1;

                q_m <= q_m_next;
            end

            DE_m <= DE;
            C0_m <= C0;
            C1_m <= C1;

            if (!DE_m) begin
                cnt <= 0;

                case ({C1_m, C0_m})
                    2'b00: q_out_reg <= 10'b1101010100;
                    2'b01: q_out_reg <= 10'b0010101011;
                    2'b10: q_out_reg <= 10'b0101010100;
                    2'b11: q_out_reg <= 10'b1010101011;
                endcase
            end else begin
                N1_q_m = N1(q_m[7:0]);
                N10_diff_q_m = N1_q_m + N1_q_m - 5'd8;

                if ((cnt == 0) || (N1_q_m == 4)) begin
                    q_out_next[9] = ~q_m[8];
                    q_out_next[8] = q_m[8];
                    q_out_next[7:0] = (q_m[8] ? q_m[7:0] : ~q_m[7:0]);
                    if (q_m[8] == 0) begin
                        cnt_next = cnt - N10_diff_q_m;
                    end else begin
                        cnt_next = cnt + N10_diff_q_m;
                    end
                end else if ( ((cnt > 0) && (N1_q_m > 4)) ||
                              ((cnt < 0) && (N1_q_m < 4)) ) begin
                    q_out_next[9] = 1'b1;
                    q_out_next[8] = q_m[8];
                    q_out_next[7:0] = ~q_m[7:0];
                    if (q_m[8]) begin
                        cnt_next = cnt - N10_diff_q_m + 8'd2;
                    end else begin
                        cnt_next = cnt - N10_diff_q_m;
                    end
                end else begin
                    q_out_next[9] = 1'b0;
                    q_out_next[8] = q_m[8];
                    q_out_next[7:0] = q_m[7:0];
                    if (q_m[8]) begin
                        cnt_next = cnt + N10_diff_q_m;
                    end else begin
                        cnt_next = cnt + N10_diff_q_m - 8'd2;
                    end
                end

                cnt <= cnt_next;
                q_out_reg <= q_out_next;
            end

            q_out <= q_out_reg;
        end
    end

endmodule
