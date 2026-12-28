//controls the timing of reading the pc and the current address



//translate op code to necessary controls


//fsm

module cpu_fsm (
    input power_button,
    input [5:0] op_code,
    input [4:0] rs,
    input [4:0] rt,
    input [4:0] rd, //to check if 00000 in register is being written to
    input [20:0] asgnvl,
    output [2:0] reg_rw,
    output [2:0] mem_rw,
    output [2:0] simp_op,
    output from_mem_or_alu, //to register
    output mem_addr_pc_mux,
    output [1:0] rs_rt_rd_wrt, //decides whether rs, rt, or rd address in sram is being written to
    output [1:0] pc_rw,
    output [1:0] cur_addr_rw,
    output [4:0] reg_addr_in
    );

    //simplified op-codes:
    //AddU  000
    //Slt   001
    //Shift 010
    //Lw    100
    //Sw    101
    //BGTZ  110
    //ASGN  111

    //controls
    assign simp_op[2:0] = op_code[2:0]; //simplified op-code for the alu


    // op-code decoder
    wire s0 = (simp_op == 3'b000);
    wire s1 = (simp_op == 3'b001);
    wire s2 = (simp_op == 3'b010);
    wire s3 = (simp_op == 3'b100);
    wire s4 = (simp_op == 3'b101);
    wire s5 = (simp_op == 3'b110);
    wire s6 = (simp_op == 3'b111);

    //essentially turns the cpu on or off
    assign pc_rw[1:0] = {power_button, power_button};
    assign cur_addr_rw[1:0] = {power_button, power_button};

    assign reg_rw[2] = (s0 | s2 | s3 | s6) & ((|reg_addr_in) | ~(|asgnvl)); //write - preventing 00000 address from being written to in execution unless 0 value is being written to it
    assign reg_rw[1] = s0 | s1 | s2 | s3 | s4 | s5 | s6 ; //read1
    assign reg_rw[0] = s0 | s1 | s2 | s3 | s4 | s5 | s6 ; //read0
    assign mem_rw[2] = s4; //write
    assign mem_rw[1] = s0 | s1 | s2 | s3 | s4 | s5 | s6; //mem1 (pc)
    assign mem_rw[0] = s3; //mem0 (from register)
    assign from_mem_or_alu = s3; //0: from alu; 1: from memory
    assign mem_addr_pc_mux = s5; //0: default next address only option; 1: can be either default or custom next address
    assign rs_rt_rd_wrt[1] = s6; //00 -> rd; 10 -> rs
    assign rs_rt_rd_wrt[0] = s3; //00 -> rd; 01 -> rt

    genvar n;
    generate
        for (n=0; n<5; n=n+1) begin: rs_rt_rd_write_dec
            mux_3to1 m2 (.a({rs[n], rt[n], rd[n]}),
                            .b(rs_rt_rd_wrt),
                            .c(reg_addr_in[n])
                            );
        end
    endgenerate

endmodule