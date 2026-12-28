//mycpu is the CPU module that should be tested

//user-accessible controls:
//clock: controls non-flipflop counting
//phi_m: controls master-side timing in flipflop
//phi_s: controls slave-side timing in flipflop
//execute: begins execution of program in memory (suggested use: boot cpu first with execute=0; then, set execute=1 to run the program)
//boot: sets cpu's x0 register to 0
//mem1: memory read port which outputs to the program counter
//mem0: memory read port which outputs to the register

//user-visible outputs:
//read1: memory's write port
//mem_rw: read/write controls for the memory's 2 read and 1 write ports
//mem_addr_pc: address in memory of the instruction (given as 32'b0 as input on the very first cycle)
//mem_addr_mem0: address in memory of data to be read to register 
//mem_addr_write: address in memory to which data will be written to from register


module mycpu (
    input clock,
    input phi_m,
    input phi_s,
    input execute,
    input boot,
    input [31:0] mem1, //mem -> spec_mem
    input [31:0] mem0, //mem -> register
    output [31:0] read1,
    output [2:0] mem_rw,
    inout [31:0] mem_addr_pc,
    inout [31:0] mem_addr_mem0,
    output [31:0] mem_addr_write
    );

    //setting up the controls
    wire [2:0] reg_rw;
    wire [2:0] simp_op;
    wire from_mem_or_alu; 
    wire mem_addr_pc_mux;
    wire [1:0] pc_rw;
    wire [1:0] exec_pc_rw;
    wire [1:0] cur_addr_rw;
    wire [1:0] rs_rt_rd_wrt;
    wire [1:0] boot_pc0_rw;
    wire start_up_control; //1 if booting; 0 if either executing or not booting

    //wires
    wire [31:0] pc_in;
    wire [31:0] pc_out;
    wire [31:0] boot_pc0_bitline;
    wire [31:0] cur_addr_out; //referring to the special memory (addr0 -> decode)
    wire [31:0] cur_addr_for_alu; //decode -> alu
    wire [5:0] op_code;
    wire [4:0] rs;
    wire [4:0] rt;
    wire [4:0] rd;
    wire [4:0] reg_addr_in; //address to write to in sram
    wire [15:0] offset;
    wire [4:0] shamt;
    wire [20:0] asgnvl;
    wire [31:0] default_nxt_addr;
    wire [31:0] read0;
    wire [31:0] alu_flags;
    wire [31:0] alu_out;
    wire [31:0] reg_in; //written to sram

    //booting: boot=1, execute=0 -> boot_pc0_bitline
    //boot=1, execute=1 -> mem1
    //boot=0, execute=1 -> mem1
    //boot=0, execute=0 -> mem1
    assign boot_pc0_bitline = {3'b111, 5'b0, 21'b0}; //setting register 00000 to value 21'b0
    assign boot_pc0_rw = 2'b11; //lol turns out it's also just 11 when executing...
    assign start_up_control = boot & ~execute;
    
    genvar p;
    generate
        for (p=0; p<32; p=p+1) begin: pc_in_dec
            mux_2to1 m0 (.a({boot_pc0_bitline[p], mem1[p]}),
                            .b(start_up_control), //1 -> booting
                            .c(pc_in[p])
                            );
        end
    endgenerate

    genvar l;
    generate
        for (l=0; l<2; l=l+1) begin: pc_rw_dec
            mux_2to1 m1 (.a({boot_pc0_rw[l], exec_pc_rw[l]}),
                            .b(start_up_control), //1 -> booting
                            .c(pc_rw[l])
                            );
        end
    endgenerate


    //special memories (pc and address) and what writes to the sram

    specreg_pc pc0 (.bitline(pc_in),
                    .clock(clock),
                    .phi_m(phi_m),
                    .phi_s(phi_s),
                    .read_or_write(pc_rw),
                    .instruction(pc_out)
                    );

    specreg_pc addr0 (.bitline(mem_addr_pc),
                        .clock(clock),
                        .phi_m(phi_m),
                        .phi_s(phi_s),
                        .read_or_write(cur_addr_rw),
                        .instruction(cur_addr_out)
                        );

    //muxes (register write, memory address)

    genvar k;
    generate
        for (k=0; k<32; k=k+1) begin: reg_write_dec
            mux_2to1 m2 (.a({mem0[k], alu_out[k]}),
                            .b(from_mem_or_alu), //1 -> from memory
                            .c(reg_in[k])
                            );
        end
    endgenerate

    genvar j;
    generate
        for (j=0; j<32; j=j+1) begin: mem_addr_mem1_dec
            mux_2to1 m3 (.a({alu_out[j], default_nxt_addr[j]}),
                            .b(alu_flags[1] & mem_addr_pc_mux), //1 -> from alu
                            .c(mem_addr_pc[j])
                            );
        end
    endgenerate

    assign mem_addr_mem0[31:0] = alu_out[31:0];
    assign mem_addr_write[31:0] = alu_out[31:0];

    //decode
    decode decode0 (.instruction(pc_out),
                    .cur_addr_in(cur_addr_out), //spec_mem -> decode
                    .rs(rs),
                    .rt(rt),
                    .rd(rd),
                    .offset(offset),
                    .asgnvl(asgnvl),
                    .shamt(shamt),
                    .default_nxt_addr(default_nxt_addr),
                    .op_code(op_code),
                    .cur_addr_out(cur_addr_for_alu)
                    );


    //cpu_fsm
    cpu_fsm cpu_fsm0 (.power_button(execute),
                        .op_code(op_code),
                        .rs(rs),
                        .rt(rt),
                        .rd(rd),
                        .asgnvl(asgnvl),
                        .reg_rw(reg_rw),
                        .mem_rw(mem_rw),
                        .simp_op(simp_op),
                        .from_mem_or_alu(from_mem_or_alu),
                        .mem_addr_pc_mux(mem_addr_pc_mux),
                        .rs_rt_rd_wrt(rs_rt_rd_wrt),
                        .pc_rw(exec_pc_rw),
                        .cur_addr_rw(cur_addr_rw),
                        .reg_addr_in(reg_addr_in)
                        );

    //alu
    alu alu0 (.A(read0),
                .B(read1),
                .C(offset),
                .D(shamt),
                .E(asgnvl),
                .reduced_op_code(simp_op),
                .cur_addr(cur_addr_for_alu),
                .bitline(alu_out),
                .flags(alu_flags)
                );

    //sram
    sram sram0 (.write(reg_in),
                .address_read0(rs),
                .address_read1(rt),
                .address_write(reg_addr_in),
                .clock(clock),
                .phi_m(phi_m),
                .phi_s(phi_s),
                .read_or_write(reg_rw),
                .read0(read0),
                .read1(read1)
                );


endmodule
