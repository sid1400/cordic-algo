module seg7_display (
    input  wire        clk,
    input  wire        rst,
    input  wire        done,
    input  wire [11:0] cos_out,
    input  wire [11:0] sin_out,

    output reg  [7:0]  an,
    output reg  [6:0]  seg,
    output reg         dp
);

    reg [11:0] cos_lat, sin_lat;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cos_lat <= 12'd0;
            sin_lat <= 12'd0;
        end else if (done) begin
            cos_lat <= cos_out;
            sin_lat <= sin_out;
        end
    end

    reg [15:0] cos_bcd_val; 
    reg [15:0] sin_bcd_val;

    wire [21:0] cos_mul = {10'd0, cos_lat} * 22'd625;
    wire [21:0] sin_mul = {10'd0, sin_lat} * 22'd625;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cos_bcd_val <= 16'd0;
            sin_bcd_val <= 16'd0;
        end else begin
            cos_bcd_val <= (cos_mul[21:8] > 14'd9999) ? 16'd9999 : {2'd0, cos_mul[21:8]};
            sin_bcd_val <= (sin_mul[21:8] > 14'd9999) ? 16'd9999 : {2'd0, sin_mul[21:8]};
        end
    end

    function automatic [15:0] bin_to_bcd;
        input [13:0] bin;
        integer k;
        reg [29:0] scratch;
        begin
            scratch = {16'd0, bin};
            for (k = 0; k < 14; k = k + 1) begin
                if (scratch[17:14] >= 4'd5) scratch[17:14] = scratch[17:14] + 4'd3;
                if (scratch[21:18] >= 4'd5) scratch[21:18] = scratch[21:18] + 4'd3;
                if (scratch[25:22] >= 4'd5) scratch[25:22] = scratch[25:22] + 4'd3;
                if (scratch[29:26] >= 4'd5) scratch[29:26] = scratch[29:26] + 4'd3;
                scratch = scratch << 1;
            end
            bin_to_bcd = scratch[29:14];
        end
    endfunction

    wire [15:0] cos_bcd = bin_to_bcd(cos_bcd_val[13:0]);
    wire [15:0] sin_bcd = bin_to_bcd(sin_bcd_val[13:0]);

    wire [3:0] cos_d3 = cos_bcd[15:12]; // thousands
    wire [3:0] cos_d2 = cos_bcd[11:8];  // hundreds
    wire [3:0] cos_d1 = cos_bcd[7:4];   // tens

    wire [3:0] sin_d3 = sin_bcd[15:12];
    wire [3:0] sin_d2 = sin_bcd[11:8];
    wire [3:0] sin_d1 = sin_bcd[7:4];

    localparam MUX_DIV = 17'd100_000;

    reg [16:0] mux_cnt;
    reg [2:0]  digit_sel;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            mux_cnt   <= 17'd0;
            digit_sel <= 3'd0;
        end else if (mux_cnt == MUX_DIV - 1) begin
            mux_cnt   <= 17'd0;
            digit_sel <= digit_sel + 1'b1;
        end else begin
            mux_cnt <= mux_cnt + 1'b1;
        end
    end

    function [6:0] digit_seg;
        input [3:0] d;
        begin
            case (d)
                4'd0: digit_seg = 7'b0111111;
                4'd1: digit_seg = 7'b0000110;
                4'd2: digit_seg = 7'b1011011;
                4'd3: digit_seg = 7'b1001111;
                4'd4: digit_seg = 7'b1100110;
                4'd5: digit_seg = 7'b1101101;
                4'd6: digit_seg = 7'b1111101;
                4'd7: digit_seg = 7'b0000111;
                4'd8: digit_seg = 7'b1111111;
                4'd9: digit_seg = 7'b1101111;
                default: digit_seg = 7'b0000000;
            endcase
        end
    endfunction

    reg [6:0] seg_h;    
    reg       dp_h;     

    always @(*) begin
        seg_h = 7'b0000000;
        dp_h  = 1'b0;
        case (digit_sel)
            3'd7: begin seg_h = digit_seg(4'd0); dp_h = 1'b1; end
            3'd6: begin seg_h = digit_seg(cos_d3); end
            3'd5: begin seg_h = digit_seg(cos_d2); end
            3'd4: begin seg_h = digit_seg(cos_d1); end
            3'd3: begin seg_h = digit_seg(4'd0); dp_h = 1'b1; end
            3'd2: begin seg_h = digit_seg(sin_d3); end
            3'd1: begin seg_h = digit_seg(sin_d2); end
            3'd0: begin seg_h = digit_seg(sin_d1); end
        endcase
    end

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            an  <= 8'hFF;
            seg <= 7'h7F;
            dp  <= 1'b1;
        end else begin
            an  <= ~(8'b1 << digit_sel);
            seg <= ~seg_h;
            dp  <= ~dp_h;
        end
    end

endmodule