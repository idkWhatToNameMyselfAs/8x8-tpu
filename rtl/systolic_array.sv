module systolic_array #(
    parameter N = 8,
    parameter ACC_WIDTH = 32
) (
    input logic clk, rst_n, valid_in, weight_sel, load_en, weight_load,
    input logic signed [N-1:0] a_in[N], w_in[N]
    output logic valid_out[N], 
    output logic signed [ACC_W-1:0] sum_out[N]
);
    //weight_sel: which weight to use, weight_load: which weight to load. 
    //2 reg each for in, w, out
    always_ff @( posedge clk, negedge rst_n ) begin
        if(!rst_n) begin
            //reset
        end
        else begin
            //load_en high, w_in into PE row 0, all PE pass weight to those below

            //valid_in high, parse in row of A, a[k] delays k cycle
        end
    end
endmodule