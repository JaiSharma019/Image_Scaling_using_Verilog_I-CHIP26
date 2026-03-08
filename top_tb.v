`timescale 1ns/1ps

module top_tb;

reg clk = 0;
reg reset = 1;
wire done;

top uut (
    .clk(clk),
    .reset(reset),
    .done(done)
);

// Clock generation
always #5 clk = ~clk;

// Simulation control
initial begin
    #22 reset = 0;   // release reset

    wait(done);      // wait until scaler finishes

    #20;
    $finish;
end

// initial begin 
//     $monitor($time, " xout = %d, yout = %d || pixin00 = %d, pixin01 = %d, pixin10 = %d, pixin11 = %d, adr0 = %d, adr6 = %d, xf=%d, yf=%d, x0 = %d, x1 = %d, y0 = %d, y1 = %d, ch = %d || I00 = %d, I01 = %d, I10 = %d, I11 = %d || a = %d, b = %d || I1 = %b, I2 = %b, IOUT = %b, I = %d || v6 = %d, dc = %d \n",
//      uut.x_out, uut.y_out, uut.pixin_addr_00, uut.pixin_addr_01, uut.pixin_addr_10, uut.pixin_addr_11, uut.addr0, uut.addr6, uut.INFIX_XYAB_x_inf, uut.INFIX_XYAB_y_inf, uut.XYAB_I0011_x0, uut.XYAB_I0011_x1, uut.XYAB_I0011_y0, uut.XYAB_I0011_y1, uut.ch, uut.I00, uut.I01, uut.I10, uut.I11, uut.ADDRIN_I12_a, uut.ADDRIN_I12_b, uut.IOUT1, uut.IOUT2, uut.IOUT, uut.I, uut.valid6, uut.done_comp);
    
// end

endmodule
