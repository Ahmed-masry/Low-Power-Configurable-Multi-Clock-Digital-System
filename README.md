# Low-power configurable multi-clock digital system

A configurable digital system in Verilog/SystemVerilog built around two clock domains, with clock gating and a configurable clock divider for low power. Commands arrive over UART; a system controller decodes them and drives an ALU, a register file and the clocking blocks, with the results returned over UART.

## Architecture

- Two clock domains: `UART_CLK` and `REF_CLK`, with reset synchronizers in each domain.
- UART front-end: receives operands, the ALU function, the clock-divider ratio and register-file accesses; returns results over UART, with parity and framing error outputs.
- `SYS_CTRL`: decodes UART commands into register-file accesses, ALU operations and clock-control settings.
- ALU with a 4-bit function select, fed from the register file; 8-bit data path (`DATA_WIDTH = 8`, `RF_ADDR = 4`).
- Low-power blocks: clock gating (`CLKG_EN` gates the ALU clock) and a configurable clock divider (`DIV_RATIO`).
- Clock-domain crossing: data synchronizer and an asynchronous FIFO (8 entries) between the UART and reference domains.

## Repository map

| Block | Contents |
| --- | --- |
| `Top/` | `SYS_TOP.v` (system top-level), `SYS_TOP_dft.v` (DFT variant of the top), `mux2X1.v` |
| `SYS_CTRL/` | `SYS_CTRL.sv` — system controller |
| `ALU/` | Arithmetic/logic unit |
| `RegFile/` | Register file |
| `UART/` | UART transmitter and receiver |
| `ASYNC_FIFO/` | Asynchronous FIFO for clock-domain crossing |
| `Clock_Divider/`, `CLKDIV_MUX/` | Configurable clock divider and its mux |
| `Clock_Gating/` | Clock-gating cells |
| `DATA_SYNC/`, `PULSE_GEN/`, `RST_SYNC/` | Data synchronizer, pulse generator, reset synchronizer |

## Verification status

This overview covers the RTL structure. No simulation results, coverage measurements or synthesis reports are supplied by this documentation; the system should be checked in simulation before reuse.
