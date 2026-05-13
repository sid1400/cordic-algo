module cordic_top (
    input  wire        clk,            // 100 MHz
    input  wire        rst,            // SW15 (N17) — active high reset
    input  wire        start,          // SW14 (M17) — pulse high to start
    input  wire [7:0]  angle_in,       // SW[7:0] (J15..U18) — angle input

    output wire        done,           // LED0 (R11)  — computation complete
    output wire [7:0]  an,             // 7-seg anodes   (active low)
    output wire [6:0]  seg,            // 7-seg cathodes (active low)
    output wire        dp              // 7-seg decimal point (active low)
);

    wire [11:0] cos_out, sin_out;

    cordic u_cordic (
        .clk       (clk),
        .rst       (rst),
        .start     (start),
        .angle_in  (angle_in),
        .cos_out   (cos_out),
        .sin_out   (sin_out),
        .done      (done)
    );

    seg7_display u_seg7 (
        .clk     (clk),
        .rst     (rst),
        .done    (done),
        .cos_out (cos_out),
        .sin_out (sin_out),
        .an      (an),
        .seg     (seg),
        .dp      (dp)
    );

endmodule
