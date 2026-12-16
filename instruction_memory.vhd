library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity instruction_memory is
    port (
        address     : in  std_logic_vector(31 downto 0);
        instruction : out std_logic_vector(31 downto 0)
    );
end entity instruction_memory;

architecture rtl of instruction_memory is
    type memory_t is array (0 to 255) of std_logic_vector(31 downto 0);
    -- Demonstration covers all ten supported instructions and x0 write protection.
    constant program : memory_t := (
         0 => x"00500093", -- ADDI x1, x0, 5
         1 => x"00700113", -- ADDI x2, x0, 7
         2 => x"002081B3", -- ADD  x3, x1, x2
         3 => x"401103B3", -- SUB  x7, x2, x1
         4 => x"00117433", -- AND  x8, x2, x1
         5 => x"001164B3", -- OR   x9, x2, x1
         6 => x"00114533", -- XOR  x10, x2, x1
         7 => x"00302023", -- SW   x3, 0(x0)
         8 => x"00002203", -- LW   x4, 0(x0)
         9 => x"00418463", -- BEQ  x3, x4, +8
        10 => x"00100293", -- ADDI x5, x0, 1 (skipped)
        11 => x"02A00293", -- ADDI x5, x0, 42
        12 => x"00121463", -- BNE  x4, x1, +8
        13 => x"00100313", -- ADDI x6, x0, 1 (skipped)
        14 => x"00200313", -- ADDI x6, x0, 2
        15 => x"06300013", -- ADDI x0, x0, 99 (write is ignored)
        others => (others => '0')
    );
begin
    process(all)
        variable word_index : natural;
    begin
        word_index := to_integer(unsigned(address(9 downto 2)));
        instruction <= program(word_index);
    end process;
end architecture rtl;
