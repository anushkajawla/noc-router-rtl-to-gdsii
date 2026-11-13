import csv
import html
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
REPORTS = ROOT / "reports"
RESULTS = REPORTS / "results.tsv"
OUTPUT = REPORTS / "index.html"

if not RESULTS.exists():
    raise SystemExit("ERROR: Run the regression script first.")

with RESULTS.open(newline="") as file:
    rows = list(csv.DictReader(file, delimiter="\t"))

total = len(rows)
passed = sum(row["Status"] == "PASS" for row in rows)
failed = total - passed
rate = (passed / total * 100) if total else 0

def read_log(path):
    if path.exists():
        return html.escape(path.read_text(errors="replace"))
    return "Log file not found."

table_rows = []

for row in rows:
    name = row["Suite"]
    status = row["Status"]
    duration = row["Duration"]
    sim_log = REPORTS / "logs" / f"{name}_simulation.log"
    compile_log = REPORTS / "logs" / f"{name}_compile.log"

    badge_class = "pass" if status == "PASS" else "fail"

    table_rows.append(f"""
    <tr>
      <td><strong>{html.escape(name)}</strong></td>
      <td><span class="badge {badge_class}">{html.escape(status)}</span></td>
      <td>{html.escape(duration)} s</td>
      <td>
        <details>
          <summary>View logs</summary>
          <h4>Simulation log</h4>
          <pre>{read_log(sim_log)}</pre>
          <h4>Compilation log</h4>
          <pre>{read_log(compile_log)}</pre>
        </details>
      </td>
    </tr>
    """)

page = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>NoC Router - Regression Dashboard</title>
<style>
* {{ box-sizing: border-box; }}
body {{
  margin: 0; padding: 32px;
  background: #f3f5f9; color: #202938;
  font-family: Arial, sans-serif;
}}
main {{ max-width: 1050px; margin: auto; }}
h1 {{ margin-bottom: 6px; }}
.subtitle {{ color: #64748b; margin-top: 0; }}
.cards {{
  display: grid; grid-template-columns: repeat(3, 1fr);
  gap: 16px; margin: 26px 0;
}}
.card {{
  background: white; padding: 22px; border-radius: 12px;
  box-shadow: 0 2px 10px #17255412;
}}
.number {{ font-size: 34px; font-weight: bold; margin-top: 8px; }}
.green {{ color: #15803d; }}
.red {{ color: #dc2626; }}
.progress {{
  height: 14px; background: #e2e8f0;
  border-radius: 20px; overflow: hidden; margin-top: 12px;
}}
.bar {{ height: 100%; background: #16a34a; width: {rate:.1f}%; }}
.panel {{
  background: white; padding: 22px; border-radius: 12px;
  margin-top: 20px; box-shadow: 0 2px 10px #17255412;
}}
table {{ width: 100%; border-collapse: collapse; }}
th, td {{
  text-align: left; padding: 14px 10px;
  border-bottom: 1px solid #e5e7eb;
}}
th {{ color: #64748b; font-size: 13px; }}
.badge {{
  padding: 5px 10px; border-radius: 20px;
  font-size: 12px; font-weight: bold;
}}
.pass {{ background: #dcfce7; color: #166534; }}
.fail {{ background: #fee2e2; color: #991b1b; }}
details {{ cursor: pointer; }}
summary {{ color: #2563eb; }}
pre {{
  background: #111827; color: #e5e7eb; padding: 12px;
  border-radius: 8px; overflow-x: auto;
  white-space: pre-wrap; font-size: 12px;
}}
footer {{ color: #64748b; margin-top: 22px; font-size: 12px; }}
@media(max-width:650px) {{
  body {{ padding: 16px; }}
  .cards {{ grid-template-columns: 1fr; }}
  table {{ font-size: 13px; }}
  th, td {{ padding: 10px 5px; }}
}}
</style>
</head>
<body>
<main>
  <h1>NoC Router Regression Dashboard</h1>
  <p class="subtitle">Automated RTL simulation results</p>

  <section class="cards">
    <div class="card">
      <div>Total test suites</div>
      <div class="number">{total}</div>
    </div>
    <div class="card">
      <div>Passed</div>
      <div class="number green">{passed}</div>
    </div>
    <div class="card">
      <div>Failed</div>
      <div class="number red">{failed}</div>
    </div>
  </section>

  <section class="panel">
    <h2>Overall pass rate: {rate:.1f}%</h2>
    <div class="progress"><div class="bar"></div></div>
    <p>{passed} of {total} test suites passed.</p>
  </section>

  <section class="panel">
    <h2>Test suite details</h2>
    <table>
      <thead>
        <tr><th>Test suite</th><th>Status</th><th>Duration</th><th>Logs</th></tr>
      </thead>
      <tbody>
        {''.join(table_rows)}
      </tbody>
    </table>
  </section>

  <footer>
    Generated from reports/results.tsv. This dashboard reports suite-level
    results, not functional coverage.
  </footer>
</main>
</body>
</html>
"""

OUTPUT.write_text(page)
print(f"Dashboard generated: {OUTPUT}")
print(f"Suites: {total} | Passed: {passed} | Failed: {failed}")
