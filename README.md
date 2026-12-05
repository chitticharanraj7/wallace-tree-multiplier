# An Efficient High Speed Wallace Tree Multiplier

Verilog-2001 implementation and FPGA evaluation of an **8×8 unsigned high-speed Wallace tree multiplier**, comparing a **conventional 3:2 carry-save + ripple-carry adder** baseline against a **proposed 5:2 / 4:2 compressor + carry-select adder** architecture (based on N. Sureka et al., *"An Efficient High Speed Wallace Tree Multiplier"*).

---

## Architecture Overview

### 1. Conventional Baseline (`verilog/conventional_wallace_multiplier.v`)
- **Partial Products:** `AND` gate array generating 8 shifted 16-bit partial-product rows.
- **Reduction Tree:** 4 levels of 16-bit `3:2` carry-save adder rows (`conv_csa_row_16` using full adders) reducing 8 rows → 2 rows.
- **Final Addition:** 16-bit ripple-carry adder (`conv_ripple_adder`).

### 2. Proposed High-Speed Architecture (`verilog/proposed.v`)
- **Partial Products:** `AND` gate array generating 64 partial-product bits (`pp`).
- **Stage 1 Reduction:** `5:2` compressors (`compressor_5_2`) across columns 4–10, plus a `4:2` compressor (col 11), full adders (cols 7, 12), and a half adder (col 8).
- **Stage 2 Reduction:** Chained multiplexer-based `4:2` compressors (`compressor_4_2`) across columns 2–14 reducing to 2 rows.
- **Final Addition:** 16-bit Carry-Select Adder (`carry_select_adder_16`) built from 4-bit `ripple_adder` blocks and parallel `incrementer_4` units.

---

## Repository Structure

```text
.
├── README.md
├── .gitignore
├── verilog/
│   ├── conventional_wallace_multiplier.v
│   ├── proposed.v
│   ├── tb_conventional_wallace_multiplier.v
│   └── tb_proposed.v
└── reports/
    ├── Conventional_LUTs.jpeg
    ├── proposed_LUTs.jpeg
    ├── conventional_timing_report.jpeg
    ├── proposed_timing_report.jpeg
    ├── FPGA_conventional_wallave_tree.jpeg
    ├── FPGA_proposed_wallace_tree.jpeg
    ├── conventional_physical_design.png
    └── proposed_physical_design.png
```

---

## Simulation

All Verilog source and testbench files are kept together in [`verilog/`](verilog/) so relative `` `include `` directives work out of the box. With **Icarus Verilog** (`iverilog` / `vvp`):

```bash
cd verilog

# Conventional baseline
iverilog -o sim_conv.vvp tb_conventional_wallace_multiplier.v
vvp sim_conv.vvp

# Proposed architecture
iverilog -o sim_prop.vvp tb_proposed.v
vvp sim_prop.vvp
```

---

## FPGA Synthesis & Timing Results (`xc7z020clg484-1`)

| Metric | Conventional | Proposed |
| --- | --- | --- |
| **Slice LUTs** (of 53,200) | 81 (<1%) | 111 (<1%) |
| **Bonded IOB** (of 200) | 32 (16%) | 32 (16%) |
| **Worst Negative Slack (WNS)** | 1.514 ns | 1.527 ns |
| **Total Negative Slack (TNS)** | 0.000 ns | 0.000 ns |
| **Worst Hold Slack (WHS)** | 4.001 ns | 4.288 ns |
| **Failing Endpoints** | 0 / 16 | 0 / 16 |

### Utilization Reports
| Conventional | Proposed |
| :---: | :---: |
| ![Conventional LUTs](reports/Conventional_LUTs.jpeg) | ![Proposed LUTs](reports/proposed_LUTs.jpeg) |

### Timing Reports
| Conventional | Proposed |
| :---: | :---: |
| ![Conventional Timing](reports/conventional_timing_report.jpeg) | ![Proposed Timing](reports/proposed_timing_report.jpeg) |

### FPGA Schematics & Physical Design
| Conventional | Proposed |
| :---: | :---: |
| ![Conventional FPGA](reports/FPGA_conventional_wallave_tree.jpeg) | ![Proposed FPGA](reports/FPGA_proposed_wallace_tree.jpeg) |
| ![Conventional Physical Design](reports/conventional_physical_design.png) | ![Proposed Physical Design](reports/proposed_physical_design.png) |
