import csv
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def load(path):
    with open(path, newline="") as file:
        return {row["corner"]: row for row in csv.DictReader(file)}


reference = load(Path(__file__).parent / "reference_summary.csv")
custom = load(Path(__file__).parent / "summary.csv")
corners = list(reference)
out_dir = Path(__file__).parent

for column, title, filename in [
    ("setup_slack_ns", "Worst Setup Slack", "worst_setup_slack.png"),
    ("hold_slack_ns", "Worst Hold Slack", "worst_hold_slack.png"),
    ("wns_ns", "Worst Negative Slack", "wns.png"),
    ("tns_ns", "Total Negative Slack", "tns.png"),
]:
    fig, ax = plt.subplots(figsize=(12, 5))
    ax.plot(corners, [float(reference[c][column]) for c in corners],
            "o-", label="10 ns reference")
    ax.plot(corners, [float(custom[c][column]) for c in corners],
            "s--", label="12.25 ns custom")
    ax.axhline(0, color="gray", linewidth=0.8)
    ax.set(title=title, xlabel="PVT corner", ylabel="Slack (ns)")
    ax.tick_params(axis="x", labelrotation=45)
    ax.legend()
    fig.tight_layout()
    fig.savefig(out_dir / filename, dpi=180)
    plt.close(fig)
    print(out_dir / filename)
