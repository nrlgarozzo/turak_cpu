//carry look ahead adder; limited to 4 bits 
module cladder #(
    parameter N = 32 //the number of bits
)   (
    input [N-1:0] a,
    input [N-1:0] b,
    output [N:0] c
    );

    wire [N-1:0] halfsum;
    wire [N:0] carry_bus;
    assign halfsum = a[N-1:0] ^ b[N-1:0];

    assign carry_bus[0] = 1'b0;
    assign carry_bus[1] = a[0]&b[0];
    genvar k;
    generate
        for (k=2; k<N+1; k=k+1) begin: cb
            assign carry_bus[k] = a[k-1]&b[k-1] | halfsum[k-1]&carry_bus[k-1];
        end
    endgenerate

    assign c[N-1:0] = halfsum ^ carry_bus[N-1:0];

    assign c[N] = carry_bus[N];  
endmodule

//generic 4-to-1 multiplexer
module mux_32t1 #(
    parameter N = 32,
    parameter N_addr = 5
)   (
    input [N-1:0] a,
    input [N_addr-1:0] b,
    output c
    );

    assign c = a[b];

endmodule

//generic 2-to-1 multiplexer
module mux_2to1 (
    input [1:0] a,
    input b,
    output c
    );

    assign c = a[b];

endmodule

//generic 3-to-1 multiplexer
module mux_3to1 (
    input [2:0] a,
    input [1:0] b,
    output c
    );

    assign c = a[b];

endmodule

//byte (8-bits) reverse operation
module byte_reverse #(
    parameter N = 8
)   (
    input [N-1:0] a,
    input b, 
    output [N-1:0] c
    );

    //reverse: 1; no-reverse: 0

    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: rows
            mux_2to1 revmod ({a[N-1-k], a[k]}, b, c[k]);
        end
    endgenerate

endmodule

//word (32-bits) reverse operation
module word_reverse #(
    parameter N = 32
)   (
    input [N-1:0] a,
    input b, 
    output [N-1:0] c
    );

    //reverse: 1; no-reverse: 0

    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: rows
            mux_2to1 revmod ({a[N-1-k], a[k]}, b, c[k]);
        end
    endgenerate

endmodule

module xbar_shift_right #(
    parameter N = 32,
    parameter N_shamt = 5
)   ( //shifts bits to the right by shamt number of bits
    input [N-1:0] a,
    input [N_shamt-1:0] shamt,
    output [N-1:0] shifted_a
    );

    assign grnd = 1'b0;

    //mux cascade; replaces with zeros
    genvar k;
    generate 
        for (k=0; k<N; k=k+1) begin: shift_muxes
            mux_32t1 sa (
                {{k{grnd}}, a[N-1:k]},
                shamt,
                shifted_a[k]
            );
        end
    endgenerate

endmodule

//memory stuff

//implementing a simulated, rather than combinational logic, srlatch
//for stability
module srlatch (
    input s,
    input r,
    output reg q,
    output not_q
);

    always @(*) begin
        if (s && !r)
            q = 1;
        else if (r && !s)
            q = 0;
    end

    assign not_q = ~q;

endmodule


module dlatch (
    input clock,
    input switch,
    output sig,
    output not_sig
    );

    srlatch dlatch1 (clock&switch, clock&~switch, sig, not_sig);

endmodule

module dflipflop (
    input clock,
    input switch,
    output sig, 
    output not_sig
    );

    wire intermediate_switch;
    wire throwaway_switch;

    dlatch master (clock, switch, intermediate_switch, throwaway_switch);

    dlatch slave (~clock, intermediate_switch, sig, not_sig);

endmodule

//read: 0
//write: 1
module mem_cell (
    input clock,
    input phi_m,
    input phi_s,
    input data,
    input rw_0,
    input rw_1,
    input rw_2,
    output mem_cell_bit0,
    output mem_cell_bit1
    );

    wire intermediate_switch;
    wire throwaway_switch;
    wire sig;
    wire not_sig;
    wire master_input;
    wire mem_cell_input;


    wire from_bitline_control;
    wire to_bitline_control;

    //for read_or_write:
    // rw_0 - 1 read or 0 do nothing 
    // rw_1 - 1 read or 0 do nothing
    // rw_2 - 1 write or 0 do nothing

    assign master_input = rw_2 & phi_m; //phi_m

    nmos (mem_cell_input, data, rw_2);

    dlatch master (master_input, mem_cell_input, intermediate_switch, throwaway_switch);
    dlatch slave (phi_s, intermediate_switch, sig, not_sig); //phi_s

    nmos (mem_cell_bit0, sig, rw_0);
    nmos (mem_cell_bit1, sig, rw_1);


endmodule


module mem_cell_decoder #(
    parameter N = 32,
    parameter N_addr = 5
)   (
    input [N_addr-1:0] address,
    input read_or_write,
    output [N-1:0] wordline
    );

    //5-to-32 decoder  
    wire [N-1:0] dec_bus;

    //decodes addresses and gives them correct read/write value
    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: addr_dec
            assign dec_bus[k] = (address == k);
            assign wordline[k] = dec_bus[k] & read_or_write;
        end
    endgenerate


endmodule

module mem7_cell_decoder #(
    parameter N = 128,
    parameter N_addr = 7
)   (
    input [N_addr-1:0] address,
    input read_or_write,
    output [N-1:0] wordline
    );

    //7-to-128 decoder  
    wire [N-1:0] dec_bus;

    //decodes addresses and gives them correct read/write value
    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: addr_dec
            assign dec_bus[k] = (address == k);
            assign wordline[k] = dec_bus[k] & read_or_write;
        end
    endgenerate


endmodule



module mem32_cell_decoder #(
    parameter N = 4294967296,
    parameter N_addr = 32
)   (
    input [N_addr-1:0] address,
    input [1:0] read_or_write,
    output [N-1:0] wordline_0,
    output [N-1:0] wordline_1
    );

    //32-to-4294967296 decoder  
    wire [N-1:0] dec_bus;

    //decodes addresses and gives them correct read/write value
    genvar k;
    generate
        for (k=0; k<N; k=k+1) begin: addr_dec
            assign dec_bus[k] = (address == k);
            assign wordline_0[k] = dec_bus[k] & read_or_write[0];
            assign wordline_1[k] = dec_bus[k] & read_or_write[1];
        end
    endgenerate


endmodule






