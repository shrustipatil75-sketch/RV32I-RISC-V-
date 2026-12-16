library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity alu is
    port (
        operand_a : in  std_logic_vector(31 downto 0);
        operand_b : in  std_logic_vector(31 downto 0);
        alu_ctrl  : in  std_logic_vector(2 downto 0);
        result    : out std_logic_vector(31 downto 0);
        zero      : out std_logic
    );
end entity alu;

architecture combinational of alu is
    constant ALU_ADD : std_logic_vector(2 downto 0) := "000";
    constant ALU_SUB : std_logic_vector(2 downto 0) := "001";
    constant ALU_AND : std_logic_vector(2 downto 0) := "010";
    constant ALU_OR  : std_logic_vector(2 downto 0) := "011";
    constant ALU_XOR : std_logic_vector(2 downto 0) := "100";
    signal result_internal : std_logic_vector(31 downto 0);
begin
    process(all)
    begin
        case alu_ctrl is
            when ALU_ADD =>
                result_internal <= std_logic_vector(signed(operand_a) + signed(operand_b));
            when ALU_SUB =>
                result_internal <= std_logic_vector(signed(operand_a) - signed(operand_b));
            when ALU_AND =>
                result_internal <= operand_a and operand_b;
            when ALU_OR =>
                result_internal <= operand_a or operand_b;
            when ALU_XOR =>
                result_internal <= operand_a xor operand_b;
            when others =>
                result_internal <= (others => '0');
        end case;
    end process;

    result <= result_internal;
    zero <= '1' when result_internal = x"00000000" else '0';
end architecture combinational;
