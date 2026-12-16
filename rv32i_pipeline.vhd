library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity rv32i_pipeline is
    port (
        clk : in std_logic;
        reset : in std_logic;
        debug_pc : out std_logic_vector(31 downto 0);
        debug_registers : out std_logic_vector(1023 downto 0);
        debug_mem0 : out std_logic_vector(31 downto 0)
    );
end entity rv32i_pipeline;

architecture structural of rv32i_pipeline is
    signal pc : std_logic_vector(31 downto 0) := (others => '0');
    signal pc_plus_4, pc_branch : std_logic_vector(31 downto 0);
    signal fetched_instruction : std_logic_vector(31 downto 0);

    signal if_id_valid : std_logic := '0';
    signal if_id_pc, if_id_instruction : std_logic_vector(31 downto 0) := (others => '0');

    signal id_ex_valid : std_logic := '0';
    signal id_ex_pc, id_ex_rs1_data, id_ex_rs2_data, id_ex_immediate : std_logic_vector(31 downto 0) := (others => '0');
    signal id_ex_rs1, id_ex_rs2, id_ex_rd : std_logic_vector(4 downto 0) := (others => '0');
    signal id_ex_alu_ctrl : std_logic_vector(2 downto 0) := "000";
    signal id_ex_alu_src, id_ex_reg_write, id_ex_mem_read, id_ex_mem_write : std_logic := '0';
    signal id_ex_result_src, id_ex_branch_eq, id_ex_branch_ne : std_logic := '0';

    signal ex_mem_valid : std_logic := '0';
    signal ex_mem_alu_result, ex_mem_store_data : std_logic_vector(31 downto 0) := (others => '0');
    signal ex_mem_rd : std_logic_vector(4 downto 0) := (others => '0');
    signal ex_mem_reg_write, ex_mem_mem_read, ex_mem_mem_write, ex_mem_result_src : std_logic := '0';

    signal mem_wb_valid : std_logic := '0';
    signal mem_wb_alu_result, mem_wb_memory_data : std_logic_vector(31 downto 0) := (others => '0');
    signal mem_wb_rd : std_logic_vector(4 downto 0) := (others => '0');
    signal mem_wb_reg_write, mem_wb_result_src : std_logic := '0';

    signal decoded_reg_write, decoded_alu_src, decoded_mem_read, decoded_mem_write : std_logic;
    signal decoded_result_src, decoded_branch_eq, decoded_branch_ne, decoded_illegal : std_logic;
    signal decoded_alu_ctrl : std_logic_vector(2 downto 0);
    signal decoded_imm_format : std_logic_vector(1 downto 0);
    signal decoded_immediate, reg_data_1, reg_data_2 : std_logic_vector(31 downto 0);
    signal forwarded_a, forwarded_b, alu_operand_b, alu_result : std_logic_vector(31 downto 0);
    signal alu_zero, branch_taken, load_use_hazard : std_logic;
    signal wb_data, data_memory_read : std_logic_vector(31 downto 0);
    signal wb_regfile_write, dmem_read_enable, dmem_write_enable : std_logic;

    function uses_rs1(opcode : std_logic_vector(6 downto 0)) return boolean is
    begin
        return opcode = "0110011" or opcode = "0010011" or
               opcode = "0000011" or opcode = "0100011" or opcode = "1100011";
    end function;

    function uses_rs2(opcode : std_logic_vector(6 downto 0)) return boolean is
    begin
        return opcode = "0110011" or opcode = "0100011" or opcode = "1100011";
    end function;
begin
    debug_pc <= pc;
    pc_plus_4 <= std_logic_vector(unsigned(pc) + 4);
    pc_branch <= std_logic_vector(unsigned(id_ex_pc) + unsigned(id_ex_immediate));
    wb_data <= mem_wb_memory_data when mem_wb_result_src = '1' else mem_wb_alu_result;
    wb_regfile_write <= mem_wb_reg_write and mem_wb_valid;
    dmem_read_enable <= ex_mem_mem_read and ex_mem_valid;
    dmem_write_enable <= ex_mem_mem_write and ex_mem_valid;
    alu_operand_b <= id_ex_immediate when id_ex_alu_src = '1' else forwarded_b;

    load_use_hazard <= '1' when if_id_valid = '1' and id_ex_valid = '1' and
        id_ex_mem_read = '1' and id_ex_rd /= "00000" and
        ((uses_rs1(if_id_instruction(6 downto 0)) and if_id_instruction(19 downto 15) = id_ex_rd) or
         (uses_rs2(if_id_instruction(6 downto 0)) and if_id_instruction(24 downto 20) = id_ex_rd))
        else '0';

    branch_taken <= '1' when id_ex_valid = '1' and
        ((id_ex_branch_eq = '1' and alu_zero = '1') or
         (id_ex_branch_ne = '1' and alu_zero = '0')) else '0';

    -- EX forwarding from the previous ALU result or the completed WB result.
    process(all)
    begin
        forwarded_a <= id_ex_rs1_data;
        forwarded_b <= id_ex_rs2_data;
        if ex_mem_valid = '1' and ex_mem_reg_write = '1' and ex_mem_result_src = '0' and
           ex_mem_rd /= "00000" and ex_mem_rd = id_ex_rs1 then
            forwarded_a <= ex_mem_alu_result;
        elsif mem_wb_valid = '1' and mem_wb_reg_write = '1' and
              mem_wb_rd /= "00000" and mem_wb_rd = id_ex_rs1 then
            forwarded_a <= wb_data;
        end if;
        if ex_mem_valid = '1' and ex_mem_reg_write = '1' and ex_mem_result_src = '0' and
           ex_mem_rd /= "00000" and ex_mem_rd = id_ex_rs2 then
            forwarded_b <= ex_mem_alu_result;
        elsif mem_wb_valid = '1' and mem_wb_reg_write = '1' and
              mem_wb_rd /= "00000" and mem_wb_rd = id_ex_rs2 then
            forwarded_b <= wb_data;
        end if;
    end process;

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                pc <= (others => '0');
                if_id_valid <= '0';
                if_id_pc <= (others => '0');
                if_id_instruction <= (others => '0');
                id_ex_valid <= '0';
                id_ex_pc <= (others => '0');
                id_ex_rs1_data <= (others => '0');
                id_ex_rs2_data <= (others => '0');
                id_ex_immediate <= (others => '0');
                id_ex_rs1 <= (others => '0');
                id_ex_rs2 <= (others => '0');
                id_ex_rd <= (others => '0');
                id_ex_alu_ctrl <= "000";
                id_ex_alu_src <= '0';
                id_ex_reg_write <= '0';
                id_ex_mem_read <= '0';
                id_ex_mem_write <= '0';
                id_ex_result_src <= '0';
                id_ex_branch_eq <= '0';
                id_ex_branch_ne <= '0';
                ex_mem_valid <= '0';
                ex_mem_alu_result <= (others => '0');
                ex_mem_store_data <= (others => '0');
                ex_mem_rd <= (others => '0');
                ex_mem_reg_write <= '0';
                ex_mem_mem_read <= '0';
                ex_mem_mem_write <= '0';
                ex_mem_result_src <= '0';
                mem_wb_valid <= '0';
                mem_wb_alu_result <= (others => '0');
                mem_wb_memory_data <= (others => '0');
                mem_wb_rd <= (others => '0');
                mem_wb_reg_write <= '0';
                mem_wb_result_src <= '0';
            else
                -- MEM/WB captures the current MEM-stage outputs.
                mem_wb_valid <= ex_mem_valid;
                mem_wb_alu_result <= ex_mem_alu_result;
                mem_wb_memory_data <= data_memory_read;
                mem_wb_rd <= ex_mem_rd;
                mem_wb_reg_write <= ex_mem_reg_write;
                mem_wb_result_src <= ex_mem_result_src;

                -- ID/EX advances unless a redirect or load-use interlock inserts a bubble.
                if branch_taken = '1' or load_use_hazard = '1' then
                    id_ex_valid <= '0';
                    id_ex_reg_write <= '0';
                    id_ex_mem_read <= '0';
                    id_ex_mem_write <= '0';
                    id_ex_branch_eq <= '0';
                    id_ex_branch_ne <= '0';
                else
                    id_ex_valid <= if_id_valid;
                    id_ex_pc <= if_id_pc;
                    if mem_wb_valid = '1' and mem_wb_reg_write = '1' and
                       mem_wb_rd /= "00000" and mem_wb_rd = if_id_instruction(19 downto 15) then
                        id_ex_rs1_data <= wb_data;
                    else
                        id_ex_rs1_data <= reg_data_1;
                    end if;
                    if mem_wb_valid = '1' and mem_wb_reg_write = '1' and
                       mem_wb_rd /= "00000" and mem_wb_rd = if_id_instruction(24 downto 20) then
                        id_ex_rs2_data <= wb_data;
                    else
                        id_ex_rs2_data <= reg_data_2;
                    end if;
                    id_ex_immediate <= decoded_immediate;
                    id_ex_rs1 <= if_id_instruction(19 downto 15);
                    id_ex_rs2 <= if_id_instruction(24 downto 20);
                    id_ex_rd <= if_id_instruction(11 downto 7);
                    id_ex_alu_ctrl <= decoded_alu_ctrl;
                    id_ex_alu_src <= decoded_alu_src;
                    id_ex_reg_write <= decoded_reg_write and if_id_valid;
                    id_ex_mem_read <= decoded_mem_read and if_id_valid;
                    id_ex_mem_write <= decoded_mem_write and if_id_valid;
                    id_ex_result_src <= decoded_result_src;
                    id_ex_branch_eq <= decoded_branch_eq and if_id_valid;
                    id_ex_branch_ne <= decoded_branch_ne and if_id_valid;
                end if;

                -- EX/MEM advances the current EX result, including forwarded store data.
                ex_mem_valid <= id_ex_valid;
                ex_mem_alu_result <= alu_result;
                ex_mem_store_data <= forwarded_b;
                ex_mem_rd <= id_ex_rd;
                ex_mem_reg_write <= id_ex_reg_write and id_ex_valid;
                ex_mem_mem_read <= id_ex_mem_read and id_ex_valid;
                ex_mem_mem_write <= id_ex_mem_write and id_ex_valid;
                ex_mem_result_src <= id_ex_result_src;

                if branch_taken = '1' then
                    pc <= pc_branch;
                    if_id_valid <= '0';
                    if_id_instruction <= (others => '0');
                elsif load_use_hazard = '1' then
                    -- Freeze PC and IF/ID while inserting one bubble into ID/EX.
                    pc <= pc;
                    if_id_valid <= if_id_valid;
                else
                    pc <= pc_plus_4;
                    if_id_valid <= '1';
                    if_id_pc <= pc;
                    if_id_instruction <= fetched_instruction;
                end if;
            end if;
        end if;
    end process;

    imem : entity work.instruction_memory
        port map (address => pc, instruction => fetched_instruction);
    decoder : entity work.instruction_decoder
        port map (
            instruction => if_id_instruction, reg_write => decoded_reg_write,
            alu_src => decoded_alu_src, alu_ctrl => decoded_alu_ctrl,
            mem_read => decoded_mem_read, mem_write => decoded_mem_write,
            result_src => decoded_result_src, branch_eq => decoded_branch_eq,
            branch_ne => decoded_branch_ne, imm_format => decoded_imm_format,
            illegal => decoded_illegal
        );
    immgen : entity work.immediate_generator
        port map (instruction => if_id_instruction, imm_format => decoded_imm_format, immediate => decoded_immediate);
    regs : entity work.register_file
        port map (
            clk => clk, reset => reset, write_enable => wb_regfile_write,
            read_addr_1 => if_id_instruction(19 downto 15),
            read_addr_2 => if_id_instruction(24 downto 20),
            write_addr => mem_wb_rd, write_data => wb_data,
            read_data_1 => reg_data_1, read_data_2 => reg_data_2,
            debug_registers => debug_registers
        );
    alu_unit : entity work.alu
        port map (operand_a => forwarded_a, operand_b => alu_operand_b,
                  alu_ctrl => id_ex_alu_ctrl, result => alu_result, zero => alu_zero);
    dmem : entity work.data_memory
        port map (
            clk => clk, reset => reset,
            read_enable => dmem_read_enable,
            write_enable => dmem_write_enable,
            address => ex_mem_alu_result, write_data => ex_mem_store_data,
            read_data => data_memory_read, debug_word_0 => debug_mem0
        );
end architecture structural;
