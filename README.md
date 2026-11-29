# RISC-V RV32I Processor Core (Verilog HDL)

Synthesizable 32-bit RISC-V (`RV32I` base integer ISA) processor designed from original RTL in Verilog HDL, verified via self-checking testbenches (Icarus Verilog/GTKWave) and open-source logic synthesis (Yosys).

## Microarchitecture (`v1.0-single-cycle`)

* **Datapath (`rtl/`):** Program Counter (`pc.v`), asynchronous Instruction ROM (`imem.v`), 32x32 Register File with hardwired `x0` (`regfile.v`), full I/S/B/U/J Immediate Generator (`imm_gen.v`), 10-operation RV32I ALU (`alu.v`), and byte/half-word/word Data RAM (`dmem.v`).
* **Control Path (`rtl/`):** Main Opcode Decoder (`control.v`), ALU Function Decoder (`alu_control.v`), and zero/signed/unsigned branch resolution unit (`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`, `JAL`, `JALR`).
* **Verification (`tb/`, `firmware/`):** Self-checking top-level testbench (`riscv_top_tb.v`) executing a hand-assembled RV32I Fibonacci sequence (`firmware/program.hex`) with register write-back and data memory store/load verification.
* **Logic Synthesis (`synth/`):** Synthesized via Yosys (`synth/riscv_stat.txt`) with zero inferred latches (`$dlatch = 0`).

![RV32I Fibonacci Execution Waveform](docs/riscv_waveform.png)

## Quick Start

```bash
# Run Single-Cycle Core Simulation
iverilog -o riscv_sim rtl/pc.v rtl/imem.v rtl/control.v rtl/regfile.v rtl/imm_gen.v rtl/alu_control.v rtl/alu.v rtl/dmem.v rtl/riscv_top.v tb/riscv_top_tb.v
vvp riscv_sim

# Run Yosys Synthesis
yosys -p "read_verilog rtl/pc.v rtl/imem.v rtl/control.v rtl/regfile.v rtl/imm_gen.v rtl/alu_control.v rtl/alu.v rtl/dmem.v rtl/riscv_top.v; synth -top riscv_top; stat"