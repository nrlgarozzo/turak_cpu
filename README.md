# turak_cpu

**objective**

the aim of this project is to get a a thorough understanding of rtl design and verification of a cpu. the final deliverable will be a risc-v 5-stage pipelined processor (base integer 32-bit with the zicsr extension and a user and machine modes) which is coded onto an fpga. the fast-track deliverable will be a custom-architecture (mips-inspired) 7-instruction single-cycle processor which can run a while-loop. 

**project timeline**

exact dates are shown for complete stages. planned dates are shown for upcoming and in progress stages.

fast-track (complete): 10/29/26 - 12/14/26  
test-suite (in progress): 12/26/26 - 01/04/26  
risc-v cpu rtl draft (in progress): 12/17/26 - 01/17/26  
risc-v cpu testing (in progress): 01/17/26 - 01/29/26  
fpga (upcoming): 02/01/26 - 02/14/26  

# fast-track

**purpose**

meant as an early deliverable from which lessons can be learned.

**quick-start** 

1) write a program in assembly and compile it using assembler.py. assembler uses direct addressing, with the first instruction address specified using '.org' handle. the first data address is always the last instruction address + 1. example program given in program.asm file (while-loop). supported instructions: addu, slt, shift, lw, sw, bgt, asgn (assigns sign-extended 32-bit integer to 5-bit address in register; r0 can only be written to if the input is 0)
2) in a testbench within a separate 'always' block, create a timing relationship similar to the one shown below for clock, phi_m, and phi_s.
   <img width="766" height="195" alt="image" src="https://github.com/user-attachments/assets/e612095d-46b5-4706-88ec-78ab1f8b8c35" />  
phi_m (phi_s) controls the opening/closing of the master (slave) latch within the dflipflop. the main requirements are that there should be some buffer time between the slave closing (opening) and master opening (closing) in order to avoid zero-delay timing issues; and that the overall period should be equal to that of the clock's period. shown above are timing relationships for clock period of 2ns.
3) in a testbench, load the program, one instruction at a time, into an instance of the memory module (regmem file).
4) wire the cpu's ports to the memory's ports as described in comments of the cpusim file
5) initialize with the following settings (assuming you immediately want to boot the cpu):  
   <img width="162" height="122" alt="image" src="https://github.com/user-attachments/assets/2ba4c9be-b658-4803-8f2f-3fee2df60ffb" />
6) after at least one cycle, set execute=1; cpu will begin executing the program.

**next steps**

1) before writing rtl for full risc-v cpu, draw a schematic of it on paper (complete)
2) build a test-suite for the full risc-v cpu; constantly re-writing testbenches and loading up gtkwave took up a lot of testing time

# test suite

# full cpu


**credit**

[ossschem by markusdd](https://github.com/markusdd/ossschem) module used for visualizing schematics and debugging
