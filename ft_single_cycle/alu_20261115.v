module and_32 #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

    assign c = a & b;

endmodule

module or_32 #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

    assign c = a | b;

endmodule

module na_and_32 #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

    assign c = ~ a & b;

endmodule

module na_or_32 #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] c
    );

    assign c = ~ a | b;

endmodule

module add #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] sum,
    output add_c,
    output add_v,
    output zero_flag
    );

    wire [N:0] full_sum;

    cladder summation (a, b, full_sum);

    assign sum[N-1:0] = full_sum[N-1:0];
    assign add_v = (a[N-1] ^ full_sum[N-1]) & (b[N-1] ^ full_sum[N-1]); //signed overflow flag
    assign add_c = full_sum[N]; //unsigned overflow flag
    assign zero_flag = ~|full_sum[N-1:0]; 
endmodule


module subtract #(
    parameter N = 32
)   ( // a-b; inverts b and adds to a
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] difference,
    output sub_c,
    output sub_v,
    output zero_flag
    );

    //calculating inverse of b
    wire [N:0] neg_b;
    wire [N-1:0] high_bit;
    wire neg_overflow;
    wire neg_zero;

    assign high_bit = 32'b1;
    cladder neg_gate (~b, high_bit, neg_b);
    assign neg_zero = ~|neg_b[N-1:0]; 

    //calculating the difference; note: carry-out of most significant bit
    //DOES NOT indicate overflow!!
    wire [N:0] diff;

    cladder diff_gate (a, neg_b[N-1:0], diff);

    //calculating the real overflow flag - overflow if leading bit in 
    //diff_gate inputs don't agree with the leading bit in difference
    assign difference[N-1:0] = diff[N-1:0];
    assign sub_c = ~(diff[N]|neg_b[N]); //basically when a < b we have issues
    assign sub_v = (a[N-1] ^ b[N-1]) & (difference[N-1] ^ a[N-1]);
    assign zero_flag = ~|difference[N-1:0];
endmodule


module slt #(
    parameter N = 32
)   ( // 1 if a<b; 0 if a>=b; assumes that we're comparing positive integers
    input [N-1:0] a,
    input [N-1:0] b,
    output [N-1:0] u32_flag,
    output sltu_flag,
    output slts_flag,
    output equal_flag
    );

    wire [N-1:0] df;
    wire sub_v;
    wire sub_c;
    subtract comparator (a, b, df, sub_c, sub_v, equal_flag);
    assign sltu_flag = sub_c;
    assign slts_flag = df[N-1] ^ sub_v;
    assign u32_flag = 32'b0; //i hope this is the correct syntax for behavioral extensions?
endmodule

module xbar_shift #(
    parameter N = 32,
    parameter N_shamt = 5
)   (
    input [N-1:0] a,
    input [N_shamt-1:0] shamt,
    input direction,
    output [N-1:0] shifted_a
    );

    //0 for right shift; 1 for left shift
    wire [N-1:0] a_inp;
    word_reverse revmod (a[N-1:0], direction, a_inp[N-1:0]);

    //applying shift
    wire [N-1:0] a_inp_shift;
    xbar_shift_right xsr (a_inp[N-1:0], shamt[N_shamt-1:0], a_inp_shift[N-1:0]);

    //reapplying shift
    word_reverse revmod_inv (a_inp_shift[N-1:0], direction, shifted_a[N-1:0]);
    
endmodule

module op_decode ( //op-code decoder which decides which of the 6 operations to select
    input [6:0] a,
    input [2:0] b,
    output c
    );

    assign c = a[0] & ~b[2] & ~b[1] & ~b[0] |
                a[1] & ~b[2] & ~b[1] & b[0] |
                a[2] & ~b[2] & b[1] & ~b[0] |
                a[3] & b[2] & ~b[1] & ~b[0] |
                a[4] & b[2] & ~b[1] & b[0] |
                a[5] & b[2] & b[1] & ~b[0] |
                a[6] & b[2] & b[1] & b[0];

endmodule



//module which executes specific instructions given two 32-bit inputs and an op-code

module alu #(
    parameter N = 32,
    parameter N_c = 3,
    parameter N_shamt = 5,
    parameter N_off = 16,
    parameter N_asgn = 21
)   (
    input [N-1:0] A,
    input [N-1:0] B,
    input [N_off-1:0] C,
    input [N_shamt-1:0] D,
    input [N_asgn-1:0] E,
    input [N_c-1:0] reduced_op_code,
    input [N-1:0] cur_addr,
    output [N-1:0] bitline,
    output [N-1:0] flags
    );

    //inputs for the 7 different operations
    wire [N-1:0] full1;
    wire [N-1:0] full2;
    wire [N_shamt-1:0] shamt;
    wire [N-1:0] offset_s;
    wire [N-1:0] asgn_val;
    assign full1 = A;
    assign full2 = B;
    assign shamt = D; //no extenion
    assign offset_s = {{16{C[N_off-1]}}, C[N_off-1:0]}; //sign extended
    assign asgn_val = {{16{1'b0}}, E[N_asgn-1:0]}; //unsigned

    //output for the 7 different operations
    wire [N-1:0] add_out;
    wire [N-1:0] slt_out;
    wire [N-1:0] shift_out;
    wire [N-1:0] lw_out;
    wire [N-1:0] sw_out;
    wire [N-1:0] bgt_out;
    wire [N-1:0] asgn_out;
    wire [N-1:0] add_flags;
    wire [N-1:0] slt_flags;
    wire [N-1:0] shift_flags;
    wire [N-1:0] lw_flags;
    wire [N-1:0] sw_flags;
    wire [N-1:0] bgt_flags;
    wire [N-1:0] asgn_flags;

    //AddU

    add rt_add (.a(full1),
                .b(full2),
                .sum(add_out),
                .add_c(add_flags[2]),
                .add_v(add_flags[1]),
                .zero_flag(add_flags[0])
                );

    //Slt

    slt rt_slt (.a(full1),
                .b(full2),
                .u32_flag(slt_out),
                .sltu_flag(slt_flags[2]),
                .slts_flag(slt_flags[1]),
                .equal_flag(slt_flags[0])
                );

    //shift

    xbar_shift it_shift (.a(full1),
                        .shamt(shamt),
                        .direction(1'b1), //left shift
                        .shifted_a(shift_out)
                        );
    assign shift_flags = 32'b000; //placeholders for now

    //Lw

    add it_ld (.a(full1), //sign extended
                .b(offset_s),
                .sum(lw_out),
                .add_c(),
                .add_v(),
                .zero_flag()
                );
    assign lw_flags = 32'b010; //placeholders for now - flag[1] =1 because we need the mux to conduct

    //Sw

    add it_st (.a(full1),
                .b(offset_s),
                .sum(sw_out),
                .add_c(),
                .add_v(),
                .zero_flag()
                );
    assign sw_flags = 32'b010; //placeholders for now

    //Bgt (greater than)

    slt it_beqeq (.a(full1),
                .b(full2),
                .u32_flag(),
                .sltu_flag(bgt_flags[2]),
                .slts_flag(bgt_flags[1]),
                .equal_flag(bgt_flags[0])
                );
    add it_beqadd (.a(cur_addr),
                    .b(offset_s),
                    .sum(bgt_out),
                    .add_c(),
                    .add_v(),
                    .zero_flag()
                    );

    //Asgn (assigns 21-bit number to address in register)

    assign asgn_out = asgn_val;
    assign asgn_flags = 32'b0;

    //selecting which output to choose

    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: op_dec_out
            op_decode alu_out_dec (.a({asgn_out[k], bgt_out[k], sw_out[k], lw_out[k], shift_out[k], slt_out[k], add_out[k]}),
                                    .b(reduced_op_code),
                                    .c(bitline[k])
                                    );
        end
    endgenerate

    genvar j;
    generate
        for (j=0; j<N; j=j+1) begin: op_dec_flag
            op_decode alu_flag_dec (.a({asgn_flags[j], bgt_flags[j], sw_flags[j], lw_flags[j], shift_flags[j], slt_flags[j], add_flags[j]}),
                                    .b(reduced_op_code),
                                    .c(flags[j])
                                    );
        end
    endgenerate

    

endmodule