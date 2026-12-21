#Python models, PE, 4×4 → 8×8 array, double-buffered weights, dataflow comparison

import numpy as np

def systolic_array(mat, W):
    #INT8 Mx8 matrix, W, add, output 
    M, N = mat.shape
    mat = mat.astype(np.uint32)
    W = W.astype(np.uint32)
    mul_reg = np.zeros((N, N), np.uint32)
    sum_reg = np.zeros((N, N), np.uint32)
    
    for c in range(M + 2*N - 2):
        #shift right, copy data to 0 columns
        mul_in, sum_in = np.zeros((N, N), np.uint32)
        mul_in[:,1:] = mul_reg[:,:-1]
        for i in range(N):
            if c - i < M and c - i >= 0:
                mul_in[i, 0] = mat[c-i, i] #c offset rows
        sum_in[1:,:] = sum_reg[:-1, :] #copy from top to bottom
        sum_reg = sum_in + mul_in * W
        mul_reg = mul_in
        
        out = []
        for i in range(N):
            #real output if diagonal, c - N - i
            out.append(int(sum_reg[N-1, i]) if 0 <= (c - N + 1 - i) < M else None)
        yield c, out