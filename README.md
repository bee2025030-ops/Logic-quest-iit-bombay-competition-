# Logic Quest | IIT Bombay – e-Yantra Robotics Competition

A collection of hardware design, digital systems, processor architecture, and embedded software implementations developed as part of **Logic Quest**, under the e-Yantra Robotics Competition organized by IIT Bombay.

This repository documents the implementation of all seven tasks, progressing from digital hardware design to building a RISC-V processor and executing software on the custom-designed CPU.

---

## Overview

The project follows a progressive hardware-to-software development approach:

- Designing and simulating digital hardware using Verilog HDL.
- Developing processor components and implementing the RISC-V instruction set architecture.
- Designing SPI-based peripheral communication.
- Converting a single-cycle processor into a five-stage pipelined CPU.
- Developing C-based algorithms for path planning and encrypted instruction processing.
- Integrating software with the custom-designed processor.

## Tasks and Implementations

| Task | Implementation | Key Concepts |
|---|---|---|
| **Task 1A** | PWM and Frequency Scaling | PWM generation, frequency division, digital logic |
| **Task 1B** | RISC-V Processor Development | Processor architecture, Verilog, instruction execution |
| **Task 1C** | RISC-V CPU Implementation | Datapath, ALU, control unit, RV32I instructions |
| **Task 2A** | SPI Communication Interface | Serial communication, SPI protocol, hardware interfacing |
| **Task 2B** | Five-Stage Pipelined RISC-V CPU | Pipeline registers, forwarding, hazard detection, stalls |
| **Task 3A** | Path Planner with Decryption | C programming, Dijkstra's algorithm, PRESENT encryption |
| **Task 3B** | Path Planner on Pipelined CPU | RISC-V compilation, CPU-software integration, simulation |

## Repository Structure

```text
Logic-quest-iit-bombay-competition/
│
├── task 1A/
│   ├── code/
│   ├── simulation/
│   └── Quartus project files
│
├── task 1B/
│   └── Implementation files
│
├── task 1C/
│   └── RISC-V CPU implementation
│
├── task 2A/
│   └── SPI implementation
│
├── task 2B/
│   └── Pipelined RISC-V CPU
│
├── task 3A/
│   └── Path planner and decryption
│
├── task 3B/
│   └── Path planner on pipelined CPU
│
└── README.md
```

Each task directory contains its corresponding implementation and supporting project files.

## Technologies and Tools

**Hardware Description and Design**
- Verilog HDL
- Intel Quartus Prime

**Simulation and Verification**
- ModelSim
- RTL Simulation
- Testbenches

**Software Development**
- C Programming
- RISC-V Instruction Set Architecture (RV32I)
- RISC-V compilation toolchain
- Shell scripting

**Core Concepts**
- Digital Logic Design
- Computer Architecture
- Processor Design
- Pipelining and Hazard Handling
- Serial Peripheral Interface (SPI)
- Algorithms and Data Structures
- Hardware–Software Integration

## Key Learning Outcomes

Through these implementations, the project explores:

1. **Digital System Design:** Designing, implementing, and simulating digital circuits using Verilog.
2. **Processor Architecture:** Understanding and implementing the internal components of a RISC-V processor.
3. **Pipelined Execution:** Implementing a five-stage pipeline and addressing data and control hazards.
4. **Peripheral Communication:** Understanding SPI communication and hardware interfacing.
5. **Algorithm Implementation:** Applying graph-based pathfinding and encryption/decryption algorithms.
6. **Hardware–Software Integration:** Executing compiled C programs on a custom-designed processor.

## Getting Started

### Prerequisites

- Intel Quartus Prime
- ModelSim / QuestaSim
- A RISC-V GCC toolchain (for Tasks 3A and 3B)
- Linux or WSL environment for running shell scripts

### Exploring the Repository

Clone the repository:

```bash
git clone https://github.com/bee2025030-ops/Logic-quest-iit-bombay-competition-.git
```

Navigate into the project:

```bash
cd Logic-quest-iit-bombay-competition-
```

Open the relevant task directory to explore its source files, simulation files, and project configurations.

**Note:** Individual tasks may have different compilation and simulation requirements. Refer to the files and instructions within each task directory.

## Competition

**Competition:** e-Yantra Robotics Competition (eYRC)  
**Theme:** Logic Quest  
**Organized by:** e-Yantra, IIT Bombay

## Acknowledgements

Sincere thanks to **e-Yantra and IIT Bombay** for providing the opportunity to explore digital design, computer architecture, processor development, and hardware–software integration through the Logic Quest competition.

---

*This repository serves as a technical record of the implementations, experiments, and learning outcomes throughout the Logic Quest competition.*
