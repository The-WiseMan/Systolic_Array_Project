# Systolic_Array_Project
A personal project to explore digital design with open-source tools by building blocks such as MAC units and systolic arrays.

## Overview
This project aims to implement a systolic array of multiply-accumulate (MAC) units for matrix multiplication. As a learning project, it focuses on building a few different, functionally correct designs. The priority is understanding the architecture and becoming familiar with the RTL design process.

## Current Status and Goals

### Status
- Built a parameterized array multiplier to test the setup.
- The design-to-GLS (gate-level simulation) pipeline is almost complete.

### Goals
- Learn basic Tcl to make the pipeline more robust.
- Design an unsigned MAC using array and Wallace tree multipliers, and learn how each works.

## Tools 
- Simulation: Varilator
- Synthesis: Yosys with Sky130 PDK
- STA: OpenSTA