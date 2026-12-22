module pe #(
    parameter int ACC_W = 32,
    parameter int DATA_W = 8
) (
    input logic clk, load_en, weight_sel, sel_in,
    input logic signed [DATA_W-1:0] w_in, a_in,
    input logic signed [ACC_W-1:0] sum_in,
    output logic signed [ACC_W-1:0] sum_out,
    output logic signed [DATA_W-1:0] w_out, a_out,
    output logic sel_out
);
    logic signed [DATA_W-1:0] w [2];
    //load sel: select which weight loaded to reg/passed next
    //sel_in: select which weight to use for calculation
    //behavior: pass a_in, w and calculated sum_out to next element, select weight based on weight_sel. no need for reset
    assign w_out = w[weight_sel];
    always_ff @( posedge clk ) begin
        if(load_en) begin
            if(weight_sel) w[1] <= w_in;
            else w[0] <= w_in;
        end
        a_out <= a_in;
        sel_out <= sel_in;
        sum_out <= sum_in + a_in * w[sel_in];
    end
endmodule