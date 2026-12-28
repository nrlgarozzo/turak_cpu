#hello

#gives three files: combined instruction/address file (for Qcing)
#a hex instruction file
#an address file

import re
import sys
import numpy as np

#need somekind of compiler to match keywords
#test = "hello; lol"
#test = test.split(";")[0]

#with open("program.asm") as f:
#    lines = f.read() #.split(";").splitlines()

#print(lines)


#class r_type

#class l_type

#class j_type
#the only thing i want the instruction type classes to perform are checks that an adequate amount of information is being passed to them


class program():

    def __init__(self, program_file_path):
        self.base_address = 00000000
        self.var_dict = dict({})
        self.var_addresses = dict({})
        self.program_file_path = program_file_path
        self.first_pass_out = dict({"variable_lines": [], "instruction_lines": []})
        self.second_pass_out = dict({"variable_lines": [], "instruction_lines": [], "variable_addresses": [], "instruction_addresses": []})
        self.address_list = []
        self.instruction_count = 0
        self.variable_count = 0 
        self.line_count = 0
        self.second_count = 0
        self.instruction_mnemonics = {"addu": ["000000", "rs", "rt", "rd"], 
                                      "slt": ["000001", "rs", "rt", "rd"],  #might be an error with slt tbh... i don't remember it storing anything to rd when i coded this....
                                      "shift": ["000010", "rs", "rt", "shamt"], #output is rd right? so make sure you pad with zeros 
                                      "lw": ["000100", "rs", "rt", "offset"], 
                                      "sw": ["000101", "rs", "rt", "offset"], 
                                      "bgt": ["000110", "rs", "rt", "offset"], 
                                      "asgn": ["000111", "rs", "assign"]
                                      }


    #unclear what first/second pass will actually take as input. will i read before hand? but doesn't that count then as second/third pass?

    def length_check(self, input_to_check, length): #error conditions
        if len(input_to_check) != length:
            sys.exit("input must be of length {l}; instead, got length {inp}".format(l=length, inp=len(input_to_check)))

    def existance_check(self, input_to_check, keyword): 
        if keyword not in input_to_check:
            sys.exit("{k} not found in {inp}".format(k=keyword, inp=input_to_check))

    def in_range(self, cond, tok, lo, hi):
        if not cond.fullmatch(tok):
            return False
        return lo <= int(tok) <= hi
        
        

    def first_pass(self):
        #keywords
        dot_org = ".org"
        variable = "var"
        var_check = "="
        end_cond = "end"

        with open(self.program_file_path, "r") as file:
            for line in file:
                if line.strip().split(";")[0].split("//")[0]: #removes blank lines and lines with only comments
                    if dot_org in line: #org condition
                        candidate_address = str(line.split(";")[0].split(dot_org)[1].strip())
                        self.length_check(input_to_check=candidate_address, length=8)
                        self.base_address = candidate_address
                    elif variable in line: #var condition
                        var_line = str(line.split(";")[0].split(variable)[1].strip())
                        self.existance_check(input_to_check=var_line, keyword=var_check)
                        candidate_variable = var_line.split(var_check)
                        self.var_dict[candidate_variable[0].strip()] = int(candidate_variable[1].strip()) #making an integer out of the text
                        self.first_pass_out["variable_lines"].append(var_line)
                        self.variable_count += 1
                        self.line_count += 1
                    elif end_cond in line: #end condition
                        pass
                    elif (line.split(" ")[0] in self.instruction_mnemonics) and (variable not in line.split(" ")[0]): #instruction condition
                        inst_line = line.split(";")[0].strip()
                        self.first_pass_out["instruction_lines"].append(inst_line)    
                        self.instruction_count += 1  
                    else: #error condition; when mnemonic isn't in self.instruction
                        sys.exit("unknown mnemonic in {l}".format(l=line))

        self.line_count = self.instruction_count + self.variable_count

    def second_pass(self):
        var_check = "="
        reg_split = "r"
        shamt_condition = re.compile(r"-?[0-9]+")
        reg_condition = re.compile(r"r[0-9]{1,2}")
        off_condition = re.compile(r"[+-]?[0-9]+") #option to include + or -
        self.second_count = self.instruction_count + int(self.base_address) #starts with this because variables are +1 after instructions

        for line in self.first_pass_out["variable_lines"]:
            var_hold = line.split(var_check)
            var_name = var_hold[0].strip()
            self.var_addresses[var_name] = f"{self.second_count & 0xFFFF:032b}"
            self.second_pass_out["variable_lines"].append(f"{self.var_dict[var_name]:08x}")
            self.second_pass_out["variable_addresses"].append(f"{self.second_count:08x}")
            self.address_list.append(f"{self.second_count:08x}")
            self.second_count += 1

        self.second_count = int(self.base_address)
        for line in self.first_pass_out["instruction_lines"]:
            blank_instruction = np.zeros(32, dtype=np.int32)
            mnemonic = line.split(" ")[0]
            inputs = line.split(" ")
            self.length_check(inputs, len(self.instruction_mnemonics[mnemonic])) #checks if we specified the correct number of inputs for each instruction
            for index, bp in enumerate(self.instruction_mnemonics[mnemonic]):
                reg_val = inputs[index].split(reg_split)[-1]
                var_plc = inputs[index].split("$")[-1]

                if index == 0: #does nothing
                    blank_instruction[0:6] = np.fromiter(bp, dtype=int)

                elif "rs" in bp:
                    if inputs[index][0] == '$':
                        if reg_condition.fullmatch(var_plc): #condition that it's r and 1-2 digits
                            if int(reg_val) < 32:
                                reg_binary = format(int(reg_val) & 0xFFFF, '05b')
                                blank_instruction[6:11] = np.fromiter(reg_binary, dtype=int)
                            else:
                                sys.exit("sram only contains 32 registers: register with value {v} referenced".format(v=int(reg_val)))
                        else: #condition if it's a variable name
                            sys.exit("{mnem} rs input expects an sram register reference: got {l} instead".format(mnem=mnemonic, l=inputs[index]))
                    else:
                        sys.exit("memory references must have $ infront of them: {l}".format(l=line))

                elif "rt" in bp:
                    if inputs[index][0] == '$':
                        if reg_condition.fullmatch(var_plc): #condition that it's r and 1-2 digits
                            if int(reg_val) < 32:
                                reg_binary = format(int(reg_val) & 0xFFFF, '05b')
                                blank_instruction[11:16] = np.fromiter(reg_binary, dtype=int)
                            else:
                                sys.exit("sram only contains 32 registers: register with value {v} referenced".format(v=int(reg_val)))
                        else: #condition if it's a variable name
                            sys.exit("{mnem} rt input expects an sram register reference: got {l} instead".format(mnem=mnemonic, l=inputs[index]))
                    else:
                        sys.exit("memory references must have $ infront of them: {l}".format(l=line))

                elif "rd" in bp:
                    if inputs[index][0] == '$':
                        if reg_condition.fullmatch(var_plc): #condition that it's r and 1-2 digits
                            if int(reg_val) < 32:
                                reg_binary = format(int(reg_val) & 0xFFFF, '05b')
                                blank_instruction[16:21] = np.fromiter(reg_binary, dtype=int)
                            else:
                                sys.exit("sram only contains 32 registers: register with value {v} referenced".format(v=int(reg_val)))
                        else: #condition if it's a variable name
                            sys.exit("{mnem} rd input expects an sram register reference: got {l} instead".format(mnem=mnemonic, l=inputs[index]))
                    else:
                        sys.exit("memory references must have $ infront of them: {l}".format(l=line))

                elif "shamt" in bp:
                    if self.in_range(shamt_condition, inputs[index], 0, 32):
                        shamt = format(int(inputs[index]) & 0xFFFF, '05b')
                        blank_instruction[21:26] = np.fromiter(shamt, dtype=int)
                    else:
                        sys.exit("'shamt' takes in integer values only; got {v} instead".format(v=inputs[index]))
                        
                elif "offset" in bp:
                    if self.in_range(off_condition, inputs[index], -32768, 32767):
                        offset = format(int(inputs[index]) & 0xFFFF, '016b')
                        blank_instruction[16:32] = np.fromiter(offset, dtype=int)
                    elif inputs[index][0] == '$' and (var_plc in self.var_dict): #variable condition
                        blank_instruction[16:32] = np.fromiter(str(self.var_addresses[var_plc])[-16:], dtype=int) #yeah... kinda assumes that each variable address is reachable by adding it to 0....
                    else:
                        sys.exit("'offset' got unexpected value {v}".format(v=inputs[index]))

                elif "assign" in bp:
                    if self.in_range(off_condition, inputs[index], -1048576, 1048575):
                        assign = format(int(inputs[index]) & 0xFFFF, '021b')
                        blank_instruction[11:32] = np.fromiter(assign, dtype=int)
                    else:
                        sys.exit("'shamt' takes in integer values only; got {v} instead".format(v=inputs[index]))
                else:
                    sys.exit("unknown error in writing second_pass instruction_list")

            final_instruction = format(int(''.join(map(str, blank_instruction)), 2), '08x')
            self.second_pass_out["instruction_lines"].append(final_instruction)
            self.address_list.append(f"{self.second_count:08x}")
            self.second_pass_out["instruction_addresses"].append(f"{self.second_count:08x}")
            self.second_count += 1

    def output_instructions(self, output_name):
        with open(output_name, "w") as file:
            for line in self.second_pass_out["instruction_lines"]:
                file.write(str(line) + "\n")
            for line in self.second_pass_out["variable_lines"]:
                file.write(str(line) + "\n")

    def output_addresses(self, output_name):
        with open(output_name, "w") as file:
            for line in self.second_pass_out["instruction_addresses"]:
                file.write(str(line) + "\n")
            for line in self.second_pass_out["variable_addresses"]:
                file.write(str(line) + "\n")

    def assemble(self, output_inst, output_addr): #uses first/second pass and combines it into one function
        self.first_pass()
        self.second_pass()
        self.output_instructions(output_inst)
        self.output_addresses(output_addr)



bruh = program("program.asm")
bruh.assemble(output_inst="test_inst.hex", output_addr="test_addr.hex")
