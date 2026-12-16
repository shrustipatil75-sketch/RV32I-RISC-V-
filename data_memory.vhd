library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity data_memory is
    port (
        clk          : in  std_logic;
        reset        : in  std_logic;
        read_enable  : in  std_logic;
        write_enable : in  std_logic;
        address      : in  std_logic_vector(31 downto 0);
        write_data   : in  std_logic_vector(31 downto 0);
        read_data    : out std_logic_vector(31 downto 0);
        debug_word_0 : out std_logic_vector(31 downto 0)
    );
end entity data_memory;

architecture rtl of data_memory is
    type memory_t is array (0 to 255) of std_logic_vector(31 downto 0);
    signal memory : memory_t := (others => (others => '0'));
    signal word_index : natural range 0 to 255;
begin
    word_index <= to_integer(unsigned(address(9 downto 2)));

    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                memory <= (others => (others => '0'));
            elsif write_enable = '1' then
                memory(word_index) <= write_data;
            end if;
        end if;
    end process;

    read_data <= memory(word_index) when read_enable = '1' else (others => '0');
    debug_word_0 <= memory(0);
end architecture rtl;
