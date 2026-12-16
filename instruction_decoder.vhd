library ieee;
use ieee.std_logic_1164.all;

entity instruction_decoder is
    port (
        instruction : in  std_logic_vector(31 downto 0);
        reg_write   : out std_logic;
        alu_src     : out std_logic;
        alu_ctrl    : out std_logic_vector(2 downto 0);
        mem_read    : out std_logic;
        mem_write   : out std_logic;
        result_src  : out std_logic;
        branch_eq   : out std_logic;
        branch_ne   : out std_logic;
        imm_format  : out std_logic_vector(1 downto 0);
        illegal     : out std_logic
    );
end entity instruction_decoder;

architecture rtl of instruction_decoder is
    constant ALU_ADD : std_logic_vector(2 downto 0) := "000";
    constant ALU_SUB : std_logic_vector(2 downto 0) := "001";
    constant ALU_AND : std_logic_vector(2 downto 0) := "010";
    constant ALU_OR  : std_logic_vector(2 downto 0) := "011";
    constant ALU_XOR : std_logic_vector(2 downto 0) := "100";
begin
    process(all)
    begin
        -- Safe defaults: an unsupported encoding performs no architectural write.
        reg_write  <= '0';
        alu_src    <= '0';
        alu_ctrl   <= ALU_ADD;
        mem_read   <= '0';
        mem_write  <= '0';
        result_src <= '0';
        branch_eq  <= '0';
        branch_ne  <= '0';
        imm_format <= "00";
        illegal    <= '0';

        case instruction(6 downto 0) is
            when "0110011" => -- R-type register arithmetic
                reg_write <= '1';
                case instruction(14 downto 12) is
                    when "000" =>
                        if instruction(31 downto 25) = "0000000" then
                            alu_ctrl <= ALU_ADD; -- ADD
                        elsif instruction(31 downto 25) = "0100000" then
                            alu_ctrl <= ALU_SUB; -- SUB
                        else
                            reg_write <= '0'; illegal <= '1';
                        end if;
                    when "111" =>
                        if instruction(31 downto 25) = "0000000" then alu_ctrl <= ALU_AND;
                        else reg_write <= '0'; illegal <= '1'; end if;
                    when "110" =>
                        if instruction(31 downto 25) = "0000000" then alu_ctrl <= ALU_OR;
                        else reg_write <= '0'; illegal <= '1'; end if;
                    when "100" =>
                        if instruction(31 downto 25) = "0000000" then alu_ctrl <= ALU_XOR;
                        else reg_write <= '0'; illegal <= '1'; end if;
                    when others => reg_write <= '0'; illegal <= '1';
                end case;

            when "0010011" => -- ADDI
                if instruction(14 downto 12) = "000" then
                    reg_write <= '1'; alu_src <= '1'; alu_ctrl <= ALU_ADD;
                    imm_format <= "00";
                else
                    illegal <= '1';
                end if;

            when "0000011" => -- LW
                if instruction(14 downto 12) = "010" then
                    reg_write <= '1'; alu_src <= '1'; alu_ctrl <= ALU_ADD;
                    mem_read <= '1'; result_src <= '1'; imm_format <= "00";
                else
                    illegal <= '1';
                end if;

            when "0100011" => -- SW
                if instruction(14 downto 12) = "010" then
                    alu_src <= '1'; alu_ctrl <= ALU_ADD; mem_write <= '1';
                    imm_format <= "01";
                else
                    illegal <= '1';
                end if;

            when "1100011" => -- BEQ / BNE
                if instruction(14 downto 12) = "000" then
                    alu_ctrl <= ALU_SUB; branch_eq <= '1'; imm_format <= "10";
                elsif instruction(14 downto 12) = "001" then
                    alu_ctrl <= ALU_SUB; branch_ne <= '1'; imm_format <= "10";
                else
                    illegal <= '1';
                end if;

            when others =>
                illegal <= '1';
        end case;
    end process;
end architecture rtl;
