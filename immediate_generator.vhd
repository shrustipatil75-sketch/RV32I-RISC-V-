library ieee;
use ieee.std_logic_1164.all;

entity immediate_generator is
    port (
        instruction : in  std_logic_vector(31 downto 0);
        imm_format  : in  std_logic_vector(1 downto 0);
        immediate   : out std_logic_vector(31 downto 0)
    );
end entity immediate_generator;

architecture rtl of immediate_generator is
begin
    process(all)
        variable imm : std_logic_vector(31 downto 0);
    begin
        imm := (others => '0');

        case imm_format is
            when "00" => -- I-type: ADDI, LW
                imm := (others => instruction(31));
                imm(11 downto 0) := instruction(31 downto 20);
            when "01" => -- S-type: SW
                imm := (others => instruction(31));
                imm(11 downto 5) := instruction(31 downto 25);
                imm(4 downto 0) := instruction(11 downto 7);
            when "10" => -- B-type: BEQ, BNE (offset is aligned to 2 bytes)
                imm := (others => instruction(31));
                imm(12) := instruction(31);
                imm(11) := instruction(7);
                imm(10 downto 5) := instruction(30 downto 25);
                imm(4 downto 1) := instruction(11 downto 8);
                imm(0) := '0';
            when others =>
                imm := (others => '0');
        end case;

        immediate <= imm;
    end process;
end architecture rtl;
