#Python models, PE, 4×4 → 8×8 array, double-buffered weights, dataflow comparison

import numpy as np
DEPTH = 256
HALF_DEPTH = 256 //2 

def systolic_array(mat, W):
    #INT8 Mx8 matrix, W, add, output 
    M, N = mat.shape
    mat = mat.astype(np.int32)
    W = W.astype(np.int32)
    mul_reg = np.zeros((N, N), np.int32)
    sum_reg = np.zeros((N, N), np.int32)
    
    for c in range(M + 2*N - 2):
        #shift right, copy data to 0 columns
        mul_in = np.zeros((N, N), np.int32)
        sum_in = np.zeros((N, N), np.int32)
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

class accumulator:
    #N=8 rams
    def __init__(self, N=8) -> None:
        self.N = N
        self.ram = np.zeros((DEPTH, N)) #need better default value tbh
    
    def step(self, c, out, first, half=0):
        #model each cycle of acc
        #half, first: flag
        #c, out: output from sa
        for i in range(self.N):
            if(out[i] == None): continue
            #find addr
            m = c - self.N + 1 - i
            addr = half * HALF_DEPTH + m 
            old = 0 if first else self.ram[addr, i]
            self.ram[addr, i] = old + out[i]
            
    def drain(self, M, half=1):
        start = half * HALF_DEPTH
        return self.ram[start:start+M].copy()
    
def run_block(acc: accumulator, A, W, half):
    #pass block to systolic, acc object of accumulator
    M, K = A.shape
    N = acc.N
    for tile in range(K//N):
        s = slice(tile * N, (tile + 1) * N) #tile * N : (tile + 1) * N
        for c, out in systolic_array(A[:,s], W[:, s]):
            acc.step(c, out, (tile==0), half)
            
        
            
