# UVM and RAL Aligner Verification

![SystemVerilog](https://img.shields.io/badge/SystemVerilog-IEEE%201800-blue)
![UVM](https://img.shields.io/badge/UVM-1.1d-orange)
![Simulator](https://img.shields.io/badge/Simulator-QuestaSim%202021.1-green)

A complete **UVM verification environment** for the **CFS Aligner**, an RTL block that receives unaligned data bytes and sends them out aligned to a size and offset configured through **APB** registers.

The environment includes APB and MD agents, a **UVM Register Abstraction Layer (RAL)** model with an explicit predictor, a cycle-aware reference model, a scoreboard, functional coverage, virtual sequences, directed and random tests, UVM transaction recording for waveform debug, and a Makefile for QuestaSim regressions.

---

## Table of Contents
- [Design Under Test](#design-under-test)
- [Testbench Architecture](#testbench-architecture)
- [UVM Component Hierarchy](#uvm-component-hierarchy)
- [Repository Structure](#repository-structure)
- [Components](#components)
- [Tests and Virtual Sequences](#tests-and-virtual-sequences)
- [Running the Simulation](#running-the-simulation)
- [Transaction Recording](#transaction-recording)
- [Credits](#credits)

---

## Design Under Test

The Aligner sits between two **MD (memory data)** interfaces and is configured over **APB**:

```
             APB (register access)
                     |
   MD RX  --> [ RX ctrl -> RX FIFO -> Aligner core -> TX FIFO -> TX ctrl ] --> MD TX
                     |
                    irq
```

- **MD RX:** receives transfers with a `data`, `offset` and `size`. Illegal transfers (bad size/offset combination) are answered with an error and dropped.
- **Aligner core:** rebuilds the byte stream into transfers of `CTRL.SIZE` bytes at `CTRL.OFFSET`.
- **MD TX:** sends the aligned transfers out.
- **Interrupts:** FIFO empty/full and maximum-drop events, masked by `IRQEN`.

### Register map

| Register | Offset | Access | Description |
|---|---|---|---|
| `CTRL`   | `0x0000` | RW | `SIZE`, `OFFSET` of the output transfers, `CLR` to clear the drop counter |
| `STATUS` | `0x000C` | RO | `CNT_DROP`, `RX_LVL`, `TX_LVL` |
| `IRQEN`  | `0x00F0` | RW | Interrupt enables |
| `IRQ`    | `0x00F4` | RW1C | `RX_FIFO_EMPTY`, `RX_FIFO_FULL`, `TX_FIFO_EMPTY`, `TX_FIFO_FULL`, `MAX_DROP` |

The full specification is in [`SPEC/`](SPEC).

---

## Testbench Architecture

<img width="530" height="445" alt="image" src="https://github.com/user-attachments/assets/d90713cb-4d64-4b22-972a-55e276d2075a" />


- The **RX**, **APB** and **TX agents** drive and monitor the three DUT interfaces.
- The **predictor** turns monitored APB transfers into register-model updates.
- The **model** holds the register model and predicts the DUT output and interrupts from the RX traffic and the register settings.
- The **scoreboard** compares the model's predictions with the TX agent's transfers, the MD responses and the `irq` line.
- The **virtual sequencer** coordinates traffic across all agents.

---

## UVM Component Hierarchy

```
testbench (top module)
├── cfs_apb_if / cfs_md_if (RX) / cfs_md_if (TX) / cfs_algn_if
├── cfs_aligner (DUT)
└── uvm_test_top : cfs_algn_test_*
    └── env : cfs_algn_env
        ├── env_config        : cfs_algn_env_config
        ├── apb_agent         : cfs_apb_agent
        │   ├── agent_config
        │   ├── sequencer
        │   ├── driver
        │   ├── monitor        (records APB_ITEM transactions)
        │   └── coverage
        ├── md_rx_agent       : cfs_md_agent_master
        │   ├── agent_config
        │   ├── sequencer
        │   ├── driver
        │   ├── monitor        (records MD_ITEM transactions)
        │   └── coverage
        ├── md_tx_agent       : cfs_md_agent_slave
        │   ├── agent_config
        │   ├── sequencer      (pending_items FIFO for responses)
        │   ├── driver
        │   ├── monitor        (records MD_ITEM transactions)
        │   └── coverage
        ├── model             : cfs_algn_model
        │   └── reg_block      : cfs_algn_reg_block (RAL)
        │       ├── CTRL
        │       ├── STATUS
        │       ├── IRQEN
        │       └── IRQ
        ├── predictor         : cfs_algn_reg_predictor   (records REG_ITEM transactions)
        ├── scoreboard        : cfs_algn_scoreboard
        ├── coverage          : cfs_algn_coverage
        └── virtual_sequencer : cfs_algn_virtual_sequencer
```

---

## Repository Structure

```
.
├── APB/        APB agent: interface, items, driver, monitor, sequencer, coverage, sequences, reg adapter
├── MD/         MD agent: master (RX) and slave (TX) variants
├── EXT/        Generic UVM base library (agent, driver, monitor, coverage, sequencer, reset handler)
├── RAL/        Register model: CTRL, STATUS, IRQEN, IRQ and the register block
├── TOP ENV/    Environment, model, scoreboard, predictor, coverage, virtual sequences, tests, testbench.sv
├── DUT/        Aligner RTL (design.sv is the compile entry point)
├── SPEC/       Aligner datasheet
├── logs/       Simulation logs and coverage databases
└── Makefile    QuestaSim build and run flow
```

---

## Components

| Component | File | Role |
|---|---|---|
| Environment | `cfs_algn_env.sv` | Builds and connects all agents, model, predictor, scoreboard and coverage |
| Reference model | `cfs_algn_model.sv` | Models the RX/TX FIFOs, alignment, drop counter, status and interrupts |
| Scoreboard | `cfs_algn_scoreboard.sv` | Checks TX data, MD responses (with watchdogs) and the interrupt line |
| Register predictor | `cfs_algn_reg_predictor.sv` | Updates the RAL mirror and checks the expected APB response for each access |
| Coverage | `cfs_algn_coverage.sv` | Covers how input transfers are split for each `CTRL.SIZE` / `CTRL.OFFSET` |
| Register item | `cfs_algn_reg_item.sv` | Decoded register access, used for waveform transaction recording |
| APB agent | `APB/` | APB master with protocol checks and coverage |
| MD agent | `MD/` | MD master (RX) and slave (TX) with randomized delays and responses |
| Base library | `EXT/` | Reusable agent/driver/monitor/coverage base classes |

---

## Tests and Virtual Sequences

### Tests

| Test | Description |
|---|---|
| `cfs_algn_test_reg_access` | Random accesses to all registers plus accesses to unmapped addresses, running in parallel |
| `cfs_algn_test_random` | Random register configuration, legal MD RX traffic, then a status check, repeated twice |
| `cfs_algn_test_random_rx_err` | Same as `random`, with 300 transfers per round, overridden through the factory to send only **illegal** RX transfers |

### Virtual sequences

| Sequence | Description |
|---|---|
| `virtual_sequence_reg_access_random` | Random reads and writes to the registers through the RAL |
| `virtual_sequence_reg_access_unmapped` | APB accesses to addresses where no register is mapped |
| `virtual_sequence_reg_config` | Randomizes and writes all RW/WO registers |
| `virtual_sequence_reg_status` | Reads all RO registers |
| `virtual_sequence_rx` | Sends one random MD RX transfer |
| `virtual_sequence_rx_err` | Constrains the RX transfer to be illegal |
| `virtual_sequence_slow_pace` | One legal RX transfer with controlled TX responses |

---

## Running the Simulation

**Requirements:** QuestaSim (tested with 2021.1, built-in UVM 1.1d) and GNU Make, with `vsim` on the `PATH`.

> Only `DUT/design.sv` and `testbench.sv` are compiled; every other file is pulled in through `` `include `` and the `+incdir` paths set in the Makefile.

| Command | Description |
|---|---|
| `make compile` | Compile the DUT and the testbench |
| `make test TEST=<name> SEED=<n>` | Run one test in batch mode |
| `make gui TEST=<name>` | Run one test in the GUI with signals and transaction streams |
| `make regress SEED=<n>` | Run all tests and merge their coverage |
| `make cov` | Open the merged coverage database |
| `make clean` / `make fresh` | Remove generated files / clean, then run the regression |

Example:

```bash
make test TEST=cfs_algn_test_random SEED=5
```

Logs are written to `logs/<test>.log`. A test passes when the UVM Report Summary shows `UVM_ERROR : 0` and `UVM_FATAL : 0`.

---

## Transaction Recording

The monitors and the predictor record every transfer as a **UVM transaction**, so it appears as a labeled box in the QuestaSim wave window next to the signals.

| Stream | Source | Shows |
|---|---|---|
| `APB_ITEM` | APB monitor | Direction, address, data, response |
| `REG_ITEM` | Register predictor | Register name and every field value |
| `MD_ITEM`  | RX and TX monitors | Offset, data bytes, response |

`make gui` enables recording with `-uvmcontrol=all` and adds the streams to the wave window after the run. Expand a stream with **+** to see each field as its own row.

---

## Credits

- The Aligner design, its specification and the verification architecture come from **Cristian Florin Slav**'s UVM course.
- The environment implementation, QuestaSim / UVM 1.1d adaptation, transaction recording and Makefile flow were done by **[Ahmed Alaa](https://github.com/Ahmedalaa1966)**.
