module systolic_array #(
    parameter N = 8,
    parameter DATA_WIDTH = 8,
    parameter ACC_WIDTH = 32
) (
    input logic clk, rst_n, valid_in, weight_sel, load_en, sel_in,
    input logic signed [DATA_WIDTH-1:0] a_in[N], w_in[N]
    output logic valid_out[N], 
    output logic signed [ACC_WIDTH-1:0] sum_out[N]
);
    //+1 in the direction of the move to avoid overflow, index N is output
    logic signed [DATA_WIDTH-1:0] a_w [N][N+1], w_w [N+1][N], a_skew[N][N+1];
    logic signed [ACC_WIDTH-1:0] sum_w [N+1][N];
    logic sel_w [N][N+1], sel_skew [N][N+1]; //moves with weight

    //set first row, set skew
    for(genvar r = 0; r < N; r++) begin
        if(r==0) begin
            assign a_w[0][0] = a_in[0];
            assign sel_w[0][0] = sel_in;
        end
        else begin
            logic [DATA_WIDTH-1:0] a_reg [r];
            logic sel_reg [r];
            always_ff @( posedge clk  ) begin
                a_reg[0] <= a_in[r];
                sel_reg[0] <= sel_in; //shfit new values in
                for (int i = 1; i < r; i++) begin
                    a_reg[i] <= a_reg[i-1]; //shift right
                    sel_reg[i] <= sel_reg[i-1];
                end
            end
            assign a_w[r][0] = a_reg[r-1]; //offset by one, latch to supposed position
            assign sel_w[r][0] = sel_reg[r-1];
        end
    end
    
    //load first row, horizontal shift
    for(genvar r = 0; r < N; r++) begin
        //for a_in, sel_in, only need to set first column, the rest auto propagate
        for(genvar c = 0; c < N; c++) begin
            pe #(
                .ACC_W(ACC_WIDTH),
                .DATA_W(DATA_W)
            ) u_pe (
                .clk(clk), .load_en(load_en), .weight_sel(weight_sel),
                .sel_in(sel_w[r][c]), .sel_out(sel_w[r][c+1]),
                .a_in(a_w[r][c]), .a_out(a_w[r][c+1]),
                .w_in(w_w[r][c]), .w_out(w_w[r+1][c]),
                .sum_in(sum_w[r][c]), .sum_out(sum_w[r+1][c]) //moves downward
            );
        end
    end
    //vertical shift
    for(genvar c = 0; c < N; c++) begin
        assign w_w[0][c] = w_in[c];
        assign sum_w[0][c] = 'd0;
        assign sum_out[c] = sum_w[N][c];
    end
    //valid_in high, valid out after 8 cycle of valid in high using shift register
    logic [2 * N - 2: 0] valids; //at N = 8, 15 bits for 15 cycles min valid 7 out high
    always_ff @( posedge clk, negedge rst_n ) begin
        if(!rst_n) v <= 'd0;
        else v <= {v[2 * N - 1:0], valid_in} //shift by one per cycle
    end
    for (genvar c = 0; c < N; c++) begin
        assign valid_out[c] = v[N-1+c]; //offset by 7 to ignore first 8 fake bits
    end
endmodule
/*
systolic array: 8x8 array of PEs. 
weight passed downward, sum passed left to right. 
output bottom row.
takes matrx input row by row

pe #(
    .ACC_W (ACC_W),
    .DATA_W(DATA_W)
) u_pe (
    .clk       (clk),
    .load_en   (load_en),
    .weight_sel(load_sel),   // same for every PE
    .sel_in    (),           // from the left
    .w_in      (),           // from above
    .a_in      (),           // from the left
    .sum_in    (),           // from above
    .sum_out   (),           // to below
    .w_out     (),           // to below
    .a_out     (),           // to the right
    .sel_out   ()            // to the right
);
*/