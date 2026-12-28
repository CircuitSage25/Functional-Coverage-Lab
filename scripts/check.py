"""Check documentation, local links, project evidence and installation files."""
from pathlib import Path
import re

for name in ["LICENSE", "README.md", "requirements.txt", ".github/metadata.txt",
             "results/summary.txt", "results/simulation.png", "tb/bench.sv"]:
    assert Path(name).stat().st_size > 0, name
text = Path("README.md").read_text()
for target in re.findall(r"\]\(([^)]+)\)", text):
    if not target.startswith(("https://", "#")):
        assert Path(target.split("#")[0]).exists(), target
assert not re.search(r"(?i)days?[ _-]*\d", text)
summary = Path("results/summary.txt").read_text()
assert summary in text and summary.count("PASS ") == 1
assert Path("results/simulation.png").read_bytes().startswith(b"\x89PNG")
print("PASS local links, verification summary and screenshot")
