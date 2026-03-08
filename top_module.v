`timescale 1ns / 1ps

// Number of channels = 1 (Grayscle)
// Number of channels = 3 (RGB)

module top #(
    parameter H_IN  = 1072,
    parameter W_IN  = 736,
    parameter H_OUT = 1500,
    parameter W_OUT = 1000,
    parameter NO_OF_CHANNELS = 3
)(
    input  clk,
    input  reset,
    output reg done
);

reg [7:0] input_image[0:(H_IN * W_IN * NO_OF_CHANNELS - 1)];
reg [7:0] output_image[0:(H_OUT * W_OUT * NO_OF_CHANNELS - 1)];

reg write_done;

initial begin
    done = 0;
    write_done = 0;
    $readmemh("input_image.hex", input_image);
end

// ------------------------------------

localparam SCALEX = (W_IN<<8)/W_OUT;
localparam SCALEY = (H_IN<<8)/H_OUT;
localparam WIDTHXOUT = $clog2(W_OUT);
localparam WIDTHYOUT = $clog2(H_OUT); // To fix the size of the registers of x_out and y_out
localparam JUMP = W_IN*NO_OF_CHANNELS;
localparam WIDTHX0 = $clog2(W_IN);
localparam WIDTHY0 = $clog2(H_IN);
localparam WIDTHXIN = WIDTHXOUT + WIDTHX0 + 8;
localparam WIDTHYIN = WIDTHYOUT + WIDTHY0 + 8;
localparam WIDTHADDRIN = $clog2(H_IN * W_IN * NO_OF_CHANNELS);
localparam WIDTHADDROUT = $clog2(H_OUT * W_OUT * NO_OF_CHANNELS);

reg [WIDTHXOUT-1:0] x_out;
reg [WIDTHYOUT-1:0] y_out;
reg [WIDTHXIN-1:0] INFIX_XYAB_x_inf;
reg [WIDTHYIN-1:0] INFIX_XYAB_y_inf;
reg [WIDTHX0-1:0] XYAB_I0011_x0, XYAB_I0011_x1;
reg [WIDTHY0-1:0] XYAB_I0011_y0, XYAB_I0011_y1;
reg [7:0] XYAB_I0011_a, XYAB_I0011_b, I0011_ADDRIN_a, I0011_ADDRIN_b, ADDRIN_I12_a, ADDRIN_I12_b, I12_I_a, I12_I_b;
reg [7:0] I00, I01, I10, I11, I;
reg signed [17:0] IOUT, IOUT1, IOUT2;

reg [WIDTHADDRIN-1:0] pixin_addr_00, pixin_addr_01, pixin_addr_10, pixin_addr_11;
reg [WIDTHADDROUT-1:0] pixout_addr, pixout_read, addr0, addr1, addr2, addr3, addr4, addr5, addr6;
reg valid0, valid1, valid2, valid3, valid4, valid5, valid6;

reg done_comp;
reg [1:0] ch, ch0, ch1, ch2, ch3, ch4, ch5, ch6;


always @(posedge clk) begin // INFIX
    if (reset) begin 
        INFIX_XYAB_x_inf <= 0;
        INFIX_XYAB_y_inf <= 0;
        valid0 <= 0;
        addr0 <= 0;
        ch0 <= 0;
    end
    else begin 
        INFIX_XYAB_x_inf <= (x_out * SCALEX);
        INFIX_XYAB_y_inf <= (y_out * SCALEY);
        if (done_comp) begin 
            addr0 <= 0;
            valid0 <= 0;
        end
        else begin 
            addr0 <= (((y_out * W_OUT) + x_out) * NO_OF_CHANNELS) + ch;
            valid0 <= 1;
        end
        ch0 <= ch;
    end
end

always @(posedge clk) begin // XYAB
    if (reset) begin 
        XYAB_I0011_a <= 0;
        XYAB_I0011_b <= 0;
        XYAB_I0011_x0 <= 0;
        XYAB_I0011_y0 <= 0;
        XYAB_I0011_x1 <= 0;
        XYAB_I0011_y1 <= 0;
        done <= 0;
        valid1 <= 0;
        addr1 <= 0;
        ch1 <= 0;
    end
    else begin 
        XYAB_I0011_x0 <= (INFIX_XYAB_x_inf >> 8);
        XYAB_I0011_y0 <= (INFIX_XYAB_y_inf >> 8);
        XYAB_I0011_x1 <= ((INFIX_XYAB_x_inf >> 8) == W_IN - 1) ? (W_IN - 1) : (INFIX_XYAB_x_inf >> 8) + 1;
        XYAB_I0011_y1 <= ((INFIX_XYAB_y_inf >> 8) == H_IN - 1) ? (H_IN - 1) : (INFIX_XYAB_y_inf >> 8) + 1;        
        XYAB_I0011_a <= INFIX_XYAB_x_inf[7:0];
        XYAB_I0011_b <= INFIX_XYAB_y_inf[7:0];
        valid1 <= valid0;
        addr1 <= addr0;
        ch1 <= ch0;
    end
end

always @(posedge clk) begin // I0011
    if (reset) begin 
        I0011_ADDRIN_a <= 0;
        I0011_ADDRIN_b <= 0;
        valid2 <= 0;
        addr2 <= 0;
        ch2 <= 0;
        pixin_addr_00 <= 0;
        pixin_addr_01 <= 0;
        pixin_addr_10 <= 0;
        pixin_addr_11 <= 0;
    end
    else begin 
        pixin_addr_00 <= (((XYAB_I0011_y0 * W_IN) + XYAB_I0011_x0) * NO_OF_CHANNELS) + ch1;
        pixin_addr_10 <= (((XYAB_I0011_y0 * W_IN) + XYAB_I0011_x1) * NO_OF_CHANNELS) + ch1;
        pixin_addr_01 <= (((XYAB_I0011_y1 * W_IN) + XYAB_I0011_x0) * NO_OF_CHANNELS) + ch1;
        pixin_addr_11 <= (((XYAB_I0011_y1 * W_IN) + XYAB_I0011_x1) * NO_OF_CHANNELS) + ch1;
        I0011_ADDRIN_a <= XYAB_I0011_a;
        I0011_ADDRIN_b <= XYAB_I0011_b;
        valid2 <= valid1;
        addr2 <= addr1;
        ch2 <= ch1;
    end
end

always @(posedge clk) begin //ADDRIN
    if (reset) begin 
        ADDRIN_I12_a <= 0;
        ADDRIN_I12_b <= 0;
        I00 <= 0;
        I01 <= 0;
        I10 <= 0;
        I11 <= 0;
        valid3 <= 0;
        addr3 <= 0;
        ch3 <= 0;
    end
    else begin 
        I00 <= input_image[pixin_addr_00];
        I10 <= input_image[pixin_addr_10];
        I01 <= input_image[pixin_addr_01];
        I11 <= input_image[pixin_addr_11];
        ADDRIN_I12_a <= I0011_ADDRIN_a;
        ADDRIN_I12_b <= I0011_ADDRIN_b;
        valid3 <= valid2;
        addr3 <= addr2;
        ch3 <= ch2;
    end
end

always @(posedge clk) begin // I12
    if (reset) begin 
        I12_I_a <= 0;
        I12_I_b <= 0;
        IOUT1 <= 0;
        IOUT2 <= 0;
        valid4 <= 0;
        addr4 <= 0;
        ch4 <= 0;
    end
    else begin 
        IOUT1 <= ((($signed({1'b0,I10}) - $signed({1'b0,I00})) * $signed({1'b0,ADDRIN_I12_a})) >>> 8) + I00;
        IOUT2 <= ((($signed({1'b0,I11}) - $signed({1'b0,I01})) * $signed({1'b0,ADDRIN_I12_a})) >>> 8) + I01;
        I12_I_a <= ADDRIN_I12_a;
        I12_I_b <= ADDRIN_I12_b;
        valid4 <= valid3;
        addr4 <= addr3;
        ch4 <= ch3;
    end
end

always @(posedge clk) begin // I
    if (reset) begin 
        IOUT <= 0;
        valid5 <= 0;
        addr5 <= 0;
        ch5 <= 0;
    end
    else begin 
        IOUT <= (((IOUT2 - IOUT1) * $signed({1'b0,I12_I_b})) >>> 8) + IOUT1;
        valid5 <= valid4;
        addr5 <= addr4;
        ch5 <= ch4;
    end 
end

always @(posedge clk) begin // ADDROUT
    if (reset) begin 
        pixout_addr <= 0;
        I <= 0;
        valid6 <= 0;
        addr6 <= 0;
        ch6 <= 0;
    end
    else begin 
        if (IOUT < 0)
            I <= 0;
        else if (IOUT > 255) 
            I <= 255;
        else
            I <= IOUT[7:0];
        valid6 <= valid5;
        addr6 <= addr5;
        ch6 <= 0;
    end
end

always @(posedge clk) begin // STORE
    if (reset) begin
    end
    else begin 
        if (valid6) begin 
        output_image[addr6] <= I;
        end
    end
end

always @(posedge clk) begin // CONTROL
    if (reset) begin 
        x_out <= 0;
        y_out <= 0;
        done_comp <= 0;
        ch <= 0;
    end
    else begin 
        if(done_comp) begin 
            if (!valid6) done <= 1;
        end
        else begin 
            if (ch == NO_OF_CHANNELS - 1) begin 
                ch <= 0;
                if(x_out == W_OUT-1) begin 
                    x_out <= 0;
                    if (y_out == H_OUT-1) begin 
                        done_comp <= 1;
                    end
                    else begin 
                        y_out <= y_out + 1;
                    end
                end
                else begin 
                    x_out <= x_out + 1;
                end
            end
            else begin 
                ch <= ch + 1;
            end
        end
    end
end

// ------------------------------------

always @(posedge clk) begin
    if (done && !write_done) begin
        write_done <= 1;
        $writememh("output_image.hex", output_image);
    end
end

endmodule