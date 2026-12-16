library ieee;
use ieee.std_logic_1164.all;
use std.env.all;

entity tb_rv32i_pipeline is
end entity tb_rv32i_pipeline;

architecture test of tb_rv32i_pipeline is
    signal clk : std_logic := '0';
    signal reset : std_logic := '1';
    signal debug_pc, debug_mem0 : std_logic_vector(31 downto 0);
    signal debug_registers : std_logic_vector(1023 downto 0);
begin
    clk <= not clk after 5 ns;
    dut : entity work.rv32i_pipeline
        port map (clk => clk, reset => reset, debug_pc => debug_pc,
                  debug_registers => debug_registers, debug_mem0 => debug_mem0);

    stimulus : process
    begin
        wait until rising_edge(clk);
        wait for 1 ns;
        reset <= '0';
        for i in 1 to 26 loop
            wait until rising_edge(clk);
            wait for 1 ns;
        end loop;
        assert debug_registers(3 * 32 + 31 downto 3 * 32) = x"0000000C"
            report "Pipeline ADD result in x3 should be 12" severity failure;
        assert debug_mem0 = x"0000000C"
            report "Pipeline SW should store 12 in memory word 0" severity failure;
        assert debug_registers(4 * 32 + 31 downto 4 * 32) = x"0000000C"
            report "Pipeline LW should load 12 into x4" severity failure;
        assert debug_registers(5 * 32 + 31 downto 5 * 32) = x"0000002A"
            report "Pipeline BEQ should skip the first x5 write" severity failure;
        assert debug_registers(6 * 32 + 31 downto 6 * 32) = x"00000002"
            report "Pipeline BNE should skip the first x6 write" severity failure;
        assert debug_registers(7 * 32 + 31 downto 7 * 32) = x"00000002"
            report "Pipeline SUB result in x7 should be 2" severity failure;
        assert debug_registers(8 * 32 + 31 downto 8 * 32) = x"00000005"
            report "Pipeline AND result in x8 should be 5" severity failure;
        assert debug_registers(9 * 32 + 31 downto 9 * 32) = x"00000007"
            report "Pipeline OR result in x9 should be 7" severity failure;
        assert debug_registers(10 * 32 + 31 downto 10 * 32) = x"00000002"
            report "Pipeline XOR result in x10 should be 2" severity failure;
        assert debug_registers(31 downto 0) = x"00000000"
            report "Pipeline x0 must remain zero after an attempted write" severity failure;
        report "PASS: five-stage RV32I demonstration program" severity note;
        stop;
        wait;
    end process;
end architecture test;
