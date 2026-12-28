"""Require each injected error to fail for its own reason, then record a clean trace."""
from pathlib import Path
import resource
import subprocess

resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
build = Path("build")
cases = {'+CORRUPT': 'FIFO ordering mismatch'}
report = []


def run(arg, label):
    result = subprocess.run(["build/obj/Vbench", arg], stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, timeout=90)
    (build / (label + ".log")).write_text(result.stdout)
    return result


for k, (argument, expected) in enumerate(cases.items(), 1):
    failed = run(argument, f"fault-{k}")
    if failed.returncode == 0 or expected not in failed.stdout or "PASS " in failed.stdout:
        raise SystemExit(f"Wrong outcome for {argument}\n{failed.stdout}")
    report.append(f"DETECTED {argument} | {expected}")


def positive(seed, label):
    result = run(f"+verilator+seed+{seed}", label)
    lines = result.stdout.splitlines()
    if result.returncode or sum(x.startswith("PASS ") for x in lines) != 1:
        raise SystemExit("Simulation failed\n" + result.stdout)
    return [x for x in lines if x.startswith(("TRACE ", "PASS "))]

report.extend(positive(42, "simulation"))

if (build / "trace.vcd").stat().st_size < 500:
    raise SystemExit("Missing waveform")
summary = "\n".join(report) + "\n"
(build / "summary.txt").write_text(summary)
print(summary, end="")
