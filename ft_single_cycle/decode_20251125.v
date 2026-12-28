//decode module

module decode #(
    parameter N = 32,
    parameter N_addr = 5,
    parameter N_off = 16,
    parameter N_asgn = 21,
    parameter N_code = 6
)   (
    input [N-1:0] instruction,
    input [N-1:0] cur_addr_in,
    output [N_addr-1:0] rs,
    output [N_addr-1:0] rt,
    output [N_addr-1:0] rd,
    output [N_off-1:0] offset,
    output [N_asgn-1:0] asgnvl,
    output [N_addr-1:0] shamt,
    output [N-1:0] default_nxt_addr,
    output [N_code-1:0] op_code,
    output [N-1:0] cur_addr_out
    );

    assign op_code = instruction[31:26];
    assign rs = instruction[25:21];
    assign rt = instruction[20:16];
    assign rd = instruction[15:11];
    assign offset = instruction[15:0]; //with extension
    assign shamt = instruction[10:6];
    assign cur_addr_out = cur_addr_in;
    assign asgnvl = instruction[20:0];
    add inc_addr (.a(cur_addr_in),
                    .b(32'b1),
                    .sum(default_nxt_addr),
                    .add_c(),
                    .add_v(),
                    .zero_flag()
                    );
endmodule