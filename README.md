# RV32I Processor Design Project

This project contains VHDL-2008 single-cycle and five-stage pipelined processors for the ten-instruction RV32I subset in the proposal. A demonstration ROM exercises arithmetic, a word store and load, and taken BEQ/BNE branches. Self-checking testbenches check the resulting registers and data memory for both implementations.

## Contents

- `src/rtl/`: ALU, register file, immediate generator, decoder, memories, and both CPU implementations.
- `src/tb/`: self-checking integration testbenches for each CPU.
- `vivado/create_project.tcl`: creates a Vivado project and imports the RTL and testbench.
- `vivado/run_simulation.tcl`: launches the Vivado simulator and runs the self-checking test.
- `vivado/clock_constraint.xdc`: common 10 ns reference clock constraint for timing analysis.
- `vivado/synthesize_single_cycle.tcl` and `vivado/synthesize_pipeline.tcl`: synthesize each CPU and save utilization and timing reports.
- `outputs/`: polished proposal document and downloadable source archive.

## Run in Vivado

1. Open the Vivado Tcl Console.
2. Change directory to this project folder.
3. Run `source vivado/create_project.tcl`.
4. For the baseline, select **Simulation Sources**, set `tb_rv32i_single_cycle` as the simulation top, and run **Run Behavioral Simulation** for 190 ns. For the pipeline, select `tb_rv32i_pipeline` and run for 280 ns.
5. Each testbench prints a PASS note and stops after checking the arithmetic results (ADD, SUB, AND, OR, XOR, ADDI), the LW/SW memory result, both taken branches, and protection of x0.

To run the single-cycle simulation from the Tcl Console after project creation, use `source vivado/run_simulation.tcl`. For the pipeline test, source `vivado/run_pipeline_simulation.tcl`.

To synthesize each version and save reports, source `vivado/synthesize_single_cycle.tcl` and `vivado/synthesize_pipeline.tcl` from the Vivado Tcl Console. The scripts use the same FPGA part and 10 ns clock constraint. The resulting utilization and timing reports are written inside the generated `vivado_project` directory.

## Run with GHDL

From the project root, analyze and run in this order (VHDL-2008):

```text
ghdl -a --std=08 src/rtl/alu.vhd src/rtl/register_file.vhd src/rtl/immediate_generator.vhd src/rtl/instruction_decoder.vhd src/rtl/instruction_memory.vhd src/rtl/data_memory.vhd src/rtl/rv32i_single_cycle.vhd src/rtl/rv32i_pipeline.vhd src/tb/tb_rv32i_single_cycle.vhd src/tb/tb_rv32i_pipeline.vhd
ghdl -e --std=08 tb_rv32i_single_cycle
ghdl -r --std=08 tb_rv32i_single_cycle
ghdl -e --std=08 tb_rv32i_pipeline
ghdl -r --std=08 tb_rv32i_pipeline
```

## Implemented scope and limitations

Supported instructions: ADD, SUB, AND, OR, XOR, ADDI, LW, SW, BEQ, and BNE. The design uses separate instruction and data memories. Both memories address 256 32-bit words through byte address bits `[9:2]`; accesses wrap within this small demonstration address space. LW and SW implement aligned 32-bit word accesses only. The instruction ROM contains a sample program in `src/rtl/instruction_memory.vhd`.

Both single-cycle and five-stage pipeline RTL are included. The pipeline resolves branches in EX, forwards ALU and write-back results, stalls for load-use hazards, and flushes younger instructions after a taken branch. No synthesis or timing results are included; those must be generated in Vivado for a stated FPGA part and clock constraint. The Tcl script selects the Artix-7 part `xc7a35tcpg236-1` and the XDC constrains `clk` to 10 ns as reproducible reference settings; change them to match a course-assigned device and clock.

## Datapath

```text
PC → Instruction Memory → Decoder / Register File → ALU → Data Memory → Write Back
 │                                      │                │
 └────────────── PC+4 / Branch Target ──┴──── Immediate ─┘
```

## Research references

1. F. Hussain and S. Sarkar, “Design and FPGA Implementation of Five Stage Pipelined RISC-V Processor,” 2024 IEEE 9th International Conference for Convergence in Technology (I2CT), DOI: <https://doi.org/10.1109/I2CT61223.2024.10544184>. Open repository record: <https://dspace.nitrkl.ac.in/dspace/handle/2080/4646>.
2. P. Nair V. M. and L. V., “Design and Implementation of 5-Stage Pipelined RISC-V Processor on FPGA,” 2024 28th International Symposium on VLSI Design and Test (VDAT), DOI: <https://doi.org/10.1109/VDAT63601.2024.10705665>.
