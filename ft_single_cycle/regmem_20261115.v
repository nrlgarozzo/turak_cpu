module sram #(
    parameter N = 32,
    parameter N_addr = 5
)   (
    input [N-1:0] write,
    input [N_addr-1:0] address_read0,
    input [N_addr-1:0] address_read1,
    input [N_addr-1:0] address_write,
    input clock, 
    input phi_m,
    input phi_s,
    input [2:0] read_or_write, //[2] write - [1] read1 - [0] read0
    output [N-1:0] read0,
    output [N-1:0] read1
    );

    wire [N-1:0] wordline_read0;
    wire [N-1:0] wordline_read1;
    wire [N-1:0] wordline_write;

    //creating the decoder
    mem_cell_decoder dec_read0 (address_read0, read_or_write[0], wordline_read0);
    mem_cell_decoder dec_read1 (address_read1, read_or_write[1], wordline_read1);
    mem_cell_decoder dec_write (address_write, read_or_write[2], wordline_write);


    //creating the sram array and connecting it to the decoder
    genvar i, j;

    generate
        for (i=0; i<N; i=i+1) begin: mem_rows
            for (j=0; j<N; j=j+1) begin: mem_cols
                mem_cell memory_cell (clock, 
                                        phi_m, 
                                        phi_s, 
                                        write[j], 
                                        wordline_read0[i], 
                                        wordline_read1[i], 
                                        wordline_write[i], 
                                        read0[j], 
                                        read1[j]
                                        );
            end
        end
    endgenerate
endmodule


module memory #( //implementing a reduced memory space
    parameter N = 32,
    parameter N_addr = 32,
    parameter N_tot = 128,
    parameter N_red_addr = 7 //reduced address size
)   (
    input [N-1:0] write,
    input [N_addr-1:0] address_mem0,
    input [N_addr-1:0] address_mem1,
    input [N_addr-1:0] address_write,
    input clock, 
    input phi_m,
    input phi_s,
    input [2:0] read_or_write, //[2] write - [1] read1 - [0] read0
    output [N-1:0] mem0,
    output [N-1:0] mem1
    );

    wire [N_tot-1:0] wordline_mem0;
    wire [N_tot-1:0] wordline_mem1;
    wire [N_tot-1:0] wordline_write;
    wire [N_red_addr-1:0] ra_mem0;
    wire [N_red_addr-1:0] ra_mem1;
    wire [N_red_addr-1:0] ra_write;

    //creating the decoder
    assign ra_mem0[N_red_addr-1:0] = address_mem0[N_red_addr-1:0]; //only reading/writing the first 7 bits of the address
    assign ra_mem1[N_red_addr-1:0] = address_mem1[N_red_addr-1:0]; 
    assign ra_write[N_red_addr-1:0] = address_write[N_red_addr-1:0]; 
    mem7_cell_decoder dec_mem0 (ra_mem0, read_or_write[0], wordline_mem0);
    mem7_cell_decoder dec_mem1 (ra_mem1, read_or_write[1], wordline_mem1);
    mem7_cell_decoder dec_write (ra_write, read_or_write[2], wordline_write);


    //creating the sram array and connecting it to the decoder
    genvar i, j;

    generate
        for (i=0; i<N_tot; i=i+1) begin: mem_rows
            for (j=0; j<N; j=j+1) begin: mem_cols
                mem_cell memory_cell (.clock(clock),
                                        .phi_m(phi_m),
                                        .phi_s(phi_s),
                                        .data(write[j]),
                                        .rw_0(wordline_mem0[i]),
                                        .rw_1(wordline_mem1[i]),
                                        .rw_2(wordline_write[i]),
                                        .mem_cell_bit0(mem0[j]),
                                        .mem_cell_bit1(mem1[j])
                                        );            
            end
        end
    endgenerate
endmodule







//what follows are the special registers which are unidirectional (separate lines for read and write)


module specreg_pc #( //holds the current instruction
    parameter N = 32
)   (
    input [N-1:0] bitline,
    input clock, 
    input phi_m,
    input phi_s,
    input [1:0] read_or_write,
    output [N-1:0] instruction
    );

    wire rw_0;
    wire rw_1;
    wire rw_2;
    assign rw_0 = read_or_write[0]; //for reading
    assign rw_1 = 1'b0;
    assign rw_2 = read_or_write[1]; //for writing

    //creating the sram array and connecting it to the decoder
    genvar j;

    generate
        for (j=0; j<N; j=j+1) begin: mem_cols
            mem_cell memory_cell (.clock(clock),
                                    .phi_m(phi_m),
                                    .phi_s(phi_s),
                                    .data(bitline[j]),
                                    .rw_0(rw_0),
                                    .rw_1(rw_1),
                                    .rw_2(rw_2),
                                    .mem_cell_bit0(instruction[j]),
                                    .mem_cell_bit1()
                                    );
        end
    endgenerate
endmodule
