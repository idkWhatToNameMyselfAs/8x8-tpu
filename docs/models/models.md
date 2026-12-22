A cycle python model of the TPU. Only the systolic array, accumulator, and a run block is simulated here. This model is used to verify the actual RTL TPU's results later on.

# systolic_array(mat, W): 
- mat: Mx8, INT8 matrix
- W: 8x8 weight matrix
The processing elements are modeled by an input and reg array. In each cycle c, mul_in takes the leftmost N-1 columns and shift in data at [c-i, i]. sum_in moves all row down by 1, leaving the top row 0 for new sums. sum_reg stores the partial sums. Last row of sum_reg is outputted every cycle.

# accumulator class
## attributes
N: size of weight matrix N x N (default 8)
ram: array DEPTH x N, model SRAM storing partial sums of systolic
## step (c, out, first, half)
- c: cycle output of systolic, used to determine which addr
- out: last row of systolic
- first, half: flags
for each column N, find the correct address for current element in out, then add it to the current sum
## drain(M, half)
- M: size of input matrix (M x N)
return the finished half of the accumulated sums

# run_block(acc: accumulator, A, W, half)
- acc: accumulator object
- A: input matrix size M x K
- W: weight matrix size K x N
- half: flag
Simulate each tile K//N, parse in sliced input matrix M x N, weight matrix N x N to systolic array. Then, call step on each row output of systolic. 