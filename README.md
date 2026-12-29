# Functional coverage of a synchronous FIFO

[![Verification](https://github.com/CircuitSage25/Functional-Coverage-Lab/actions/workflows/verify.yml/badge.svg?branch=main)](https://github.com/CircuitSage25/Functional-Coverage-Lab/actions/workflows/verify.yml) · [Design](rtl/fifo.sv) · [Testbench](tb/bench.sv) · [Simulation log](results/summary.txt)

Measure which operations were attempted at each queue depth. A full FIFO rejecting a push and a full FIFO replacing its oldest item exercise different behavior.

## Simulation Results (Required)

The annotated reference below pairs the test requirements with the original simulation output. The console also records the faults injected to test the checker.

A full four-entry FIFO must reject the fifth push. The next successful pop must return the oldest byte, `0B`.

![Annotated reference for FIFO – full boundary](results/simulation.png)

## Simulation Results (Observed)

Native GTKWave 3.3.121 capture from the Verilator simulation. Marker times are in nanoseconds and bus values are hexadecimal.

**76 ns** · After the pop, `dout=0B`, `read_ok=1` and `level=3`. The rejected write did not overwrite the oldest byte.

![GTKWave capture of FIFO – full boundary](results/gtkwave.png)

<details>
<summary>Reopen this waveform in GTKWave</summary>

After installing the project dependencies and GTKWave, run `make verify` from the repository root. Open the generated trace with the saved signal layout and marker.

```sh
gtkwave -6 -r results/gtkwave.rc build/trace.vcd results/gtkwave.gtkw
```

</details>

## Architecture

```mermaid
flowchart TD
D[Directed commands] --> F[Four-entry FIFO]
D --> Q[Reference queue]
F --> S[Data and handshake checker]
Q --> S
D --> C[Operation by prior depth]
C --> H[Native cross and hit matrix]
```

The covergroup samples the requested operation and occupancy before the active edge. The command is `{push,pop}`. Four named command bins cross five depths, giving 20 reachable combinations. Rejected attempts count as coverage. They must leave the queue unchanged.

| Pre-state | Simultaneous push and pop |
|---|---|
| Empty | Store input without bypassing it to the reader |
| Partly filled | Return the head and append the new byte |
| Full | Return the old head and reuse the released slot |

The first ten requests fill and drain the FIFO, including one rejected operation at each boundary. The second sequence explicitly visits idle and simultaneous requests at every depth. The [cross matrix](results/cross.csv) lists hit counts from empty through full. The runner compares each native coverage.dat bin with the independent counter for that command and depth.

## Reproduce the run

Use Linux with Git, Perl, GNU Make, a C++20 compiler (g++ 12 or later) and Python 3.12. From a fresh checkout, install the [pinned simulator dependencies](requirements.txt) in a virtual environment.

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
make verify
python scripts/check.py
```

The [compiler launcher](scripts/simulator.py) uses the pinned Python wheel even when an older Verilator is on the system PATH. Check the active version with `python3 scripts/simulator.py --version`.

The [runner](scripts/verify.py) writes logs and a GTKWave-compatible `build/trace.vcd`. To regenerate the annotated reference locally, install Playwright with `python -m pip install playwright`, run `python -m playwright install chromium` and use `make capture`. The [workflow](.github/workflows/verify.yml) compares a fresh summary with the published result.

## Verification results

A SystemVerilog queue models data order, accept signals and held output. The simulator covergroup and a separate 4 × 5 hit matrix must both reach the target. A corrupt read must fail the ordering check.

```text
DETECTED +CORRUPT | FIFO ordering mismatch
TRACE fill/drain reached 10 of 20 cross bins
TRACE op=00 hits=1 1 1 1 1
TRACE op=01 hits=1 2 2 2 2
TRACE op=10 hits=1 2 2 2 1
TRACE op=11 hits=1 1 1 1 1
TRACE native covergroup=100.00%
PASS 20/20 cross bins | 27 samples | 12 writes | 12 ordered reads
```

## Generic synthesis

With Yosys 0.52 on your PATH, run `make synth`. The [synthesis report](results/synthesis.txt) records the mapped logic for `fifo` and the structural check. The testbench is excluded. The netlist in `build/netlist.v` has no device timing model. The functional tests above exercise the SystemVerilog source.

## Scope and next experiment

The cross measures requested operation and occupancy only. It excludes reset history and long sequences. A useful extension is coverage of back-to-back pointer wraps.

## Interview questions

- Why sample depth before the clock edge?
- Can a FIFO reach every cross bin while returning incorrect data?

[IEEE 1800 SystemVerilog](https://standards.ieee.org/ieee/1800/7743/) · [Verilator manual](https://verilator.org/guide/latest/) · [MIT license](LICENSE)

[Portfolio](https://github.com/CircuitSage25/ECE-Engineering-Portfolio) · [Related lab · Packet decoder](https://github.com/CircuitSage25/SystemVerilog-Fundamentals)
