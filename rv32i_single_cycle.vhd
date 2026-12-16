library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rv32i_single_cycle is
    port (
        clk       : in  std_logic;
        reset     : in  std_logic;
        debug_pc  : out std_logic_vector(31 downto 0);
        debug_registers : out std_logic_vector(1023 downto 0);
        debug_mem0 : out std_logic_vector(31 downto 0)
    );
end entity rv32i_single_cycle;

architecture structural of rv32i_single_cycle is
    signal pc : std_logic_vector(31 downto 0) := (others => '0');
    signal pc_plus_4, pc_branch : std_logic_vector(31 downto 0);
    signal instruction, immediate : std_logic_vector(31 downto 0);
    signal read_data_1, read_data_2, alu_operand_b : std_logic_vector(31 downto 0);
    signal alu_result, memory_read_data, writeback_data : std_logic_vector(31 downto 0);
    signal alu_zero : std_logic;
    signal reg_write, alu_src, mem_read, mem_write, result_src : std_logic;
    signal branch_eq, branch_ne, illegal : std_logic;
    signal alu_ctrl : std_logic_vector(2 downto 0);
    signal imm_format : std_logic_vector(1 downto 0);
    signal branch_taken : std_logic;
begin
    pc_plus_4 <= std_logic_vector(unsigned(pc) + 4);
    pc_branch <= std_logic_vector(unsigned(pc) + unsigned(immediate));
    branch_taken <= (branch_eq and alu_zero) or (branch_ne and not alu_zero);
    alu_operand_b <= immediate when alu_src = '1' else read_data_2;
    writeback_data <= memory_read_data when result_src = '1' else alu_result;
    debug_pc <= pc;

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                pc <= (others => '0');
            elsif branch_taken = '1' then
                pc <= pc_branch;
            else
                pc <= pc_plus_4;
            end if;
        end if;
    end process;

    imem : entity work.instruction_memory
        port map (address => pc, instruction => instruction);
    decoder : entity work.instruction_decoder
        port map (
            instruction => instruction, reg_write => reg_write,
            alu_src => alu_src, alu_ctrl => alu_ctrl, mem_read => mem_read,
            mem_write => mem_write, result_src => result_src,
            branch_eq => branch_eq, branch_ne => branch_ne,
            imm_format => imm_format, illegal => illegal
        );
    immgen : entity work.immediate_generator
        port map (instruction => instruction, imm_format => imm_format, immediate => immediate);
    regs : entity work.register_file
        port map (
            clk => clk, reset => reset, write_enable => reg_write,
            read_addr_1 => instruction(19 downto 15),
            read_addr_2 => instruction(24 downto 20),
            write_addr => instruction(11 downto 7), write_data => writeback_data,
            read_data_1 => read_data_1, read_data_2 => read_data_2,
            debug_registers => debug_registers
        );
    alu_unit : entity work.alu
        port map (
            operand_a => read_data_1, operand_b => alu_operand_b,
            alu_ctrl => alu_ctrl, result => alu_result, zero => alu_zero
        );
    dmem : entity work.data_memory
        port map (
            clk => clk, reset => reset, read_enable => mem_read,
            write_enable => mem_write, address => alu_result,
            write_data => read_data_2, read_data => memory_read_data,
            debug_word_0 => debug_mem0
        );
end architecture structural;
