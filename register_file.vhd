library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity register_file is
    port (
        clk          : in  std_logic;
        reset        : in  std_logic;
        write_enable : in  std_logic;
        read_addr_1  : in  std_logic_vector(4 downto 0);
        read_addr_2  : in  std_logic_vector(4 downto 0);
        write_addr   : in  std_logic_vector(4 downto 0);
        write_data  : in  std_logic_vector(31 downto 0);
        read_data_1  : out std_logic_vector(31 downto 0);
        read_data_2  : out std_logic_vector(31 downto 0);
        debug_registers : out std_logic_vector(1023 downto 0)
    );
end entity register_file;

architecture rtl of register_file is
    type register_array_t is array (0 to 31) of std_logic_vector(31 downto 0);
    signal registers : register_array_t := (others => (others => '0'));
begin
    process(clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                registers <= (others => (others => '0'));
            elsif write_enable = '1' and write_addr /= "00000" then
                registers(to_integer(unsigned(write_addr))) <= write_data;
            end if;
        end if;
    end process;

    -- x0 is architecturally fixed at zero regardless of stored state.
    read_data_1 <= (others => '0') when read_addr_1 = "00000" else
                   registers(to_integer(unsigned(read_addr_1)));
    read_data_2 <= (others => '0') when read_addr_2 = "00000" else
                   registers(to_integer(unsigned(read_addr_2)));

    gen_debug_registers : for i in 0 to 31 generate
        debug_registers(i * 32 + 31 downto i * 32) <=
            (others => '0') when i = 0 else registers(i);
    end generate;
end architecture rtl;
