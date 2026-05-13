module cordic (
    input wire clk,
    input wire rst,
    input wire start,
    input wire [7:0] angle_in,  // angle in 8 bit with 90 being 256
    output reg [11:0] cos_out,    // 12 bit cos value
    output reg [11:0] sin_out,    // 12 bit sin value
    output reg done
);


    reg [11:0] atan_table [11:0];// table with all the precoded values
    
    initial begin
        atan_table[0] = 12'd2048;  // dont use for hyperbolic 
        atan_table[1] = 12'd1209;   //12'd1433 for hyperbolic
        atan_table[2] = 12'd638;   //12'dd666
        atan_table[3] = 12'd324;   //12'd328
        atan_table[4] = 12'd162;   //12'd163
        atan_table[5] = 12'd81;    //12'd82
        atan_table[6] = 12'd40;    //12'd41
        atan_table[7] = 12'd20;    //12'd20
        atan_table[8] = 12'd10;    //12'd10
        atan_table[9] = 12'd5;    //12'd5
        atan_table[10] = 12'd2;  //12'd3
        atan_table[11] = 12'd1;      //12'd1
    end

    // State machine
    localparam IDLE = 4'd0;
    localparam COMPUTE = 4'd1;
    localparam FINISH = 4'd2;
    
    reg [3:0] state;
    reg [3:0] iteration;
    
    reg [24:0] x, y; //reges to store cos and sin
    reg [12:0] z; // reg to store the angle ... one more for sign
    
    localparam [11:0] CORDIC_GAIN = 12'd2487;  //12'dd3394
    
    // Temporary variables for rotation calculation
    wire [24:0] x_shifted, y_shifted;
    assign x_shifted = $signed(x) >>> iteration;
    assign y_shifted = $signed(y) >>> iteration;

    //comparator code
    wire compout;
    comparator #(13)comp(z,13'b0,compout);
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            iteration <= 4'd0;
            x <= 25'd0;
            y <= 25'd0;
            z <= 9'd0;
            cos_out <= 12'd0;
            sin_out <= 12'd0;
            done <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        // Initialize CORDIC
                        x <= {1'b0,CORDIC_GAIN,12'b0};  // Start with K value
                        y <= 25'h0;
                        z <= {1'b0,angle_in,4'b0000};  
                        iteration <= 4'd0;
                        state <= COMPUTE;
                    end
                end
                
                COMPUTE: begin
                    if (iteration != 12) begin
                        if (compout == 0) begin //front shift
                            z <= z - {1'b0,atan_table[iteration]};
                            x <= x - y_shifted; //flip sign for hyperbolic
                            y <= y + x_shifted;
                        end else begin  //back shift
                            z <= z + {1'b0,atan_table[iteration]};
                            x <= x + y_shifted; //flip sign for hyperbolic
                            y <= y - x_shifted;
                        end
                        iteration <= iteration + 1'b1;
                    end else begin
                        state <= FINISH;
                    end
                end
                
                FINISH: begin
                    cos_out <= x[24]?12'b0:x[23:12];
                    sin_out <= y[24]?12'b0:y[23:12];
                    done <= 1'b1;
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule

module comparator #(parameter size = 12)(input wire[size-1:0] inp1, input wire[size-1:0] inp2, output wire out);
    wire [size-1:0]sub;
    assign sub = inp1 - inp2;
    assign out = sub[size-1];
endmodule