"""One diagram: the code read by soul_reading, put in its place by soul_places, and made ready for
a page. What is in it, is told in bymysoul. bymymind uses it too."""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import soul_places  # noqa: E402
import soul_reading  # noqa: E402


def diagram(code, title="", line=0):
    found = soul_reading.read(code)
    soul_places.place(found)
    nodes = found["nodes"]
    number = {key: at for at, key in enumerate(nodes)}
    order = sorted(nodes, key=lambda key: (nodes[key]["col"], nodes[key]["row"]))
    return {
        "title": title, "line": line, "code": code.rstrip("\n"),
        "nodes": [{"key": key, "along": order.index(key) / max(1, len(order) - 1)}
                  | {name: value for name, value in node.items() if name != "under"} for key, node in nodes.items()],
        "edges": [edge | {"from": number[edge["from"]], "to": number[edge["to"]]} for edge in found["edges"]],
        "lanes": found["lanes"], "problems": found["problems"],
    }
