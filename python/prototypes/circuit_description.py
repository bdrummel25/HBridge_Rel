"""Describe the circuit of spice/HBridge_aging.asc: parts, values, nets and a drawing.

The script reads the schematic and matlab_params.inc, so the description follows
the schematic. It does three things:
  1. prints a table of every part with its value (parameters resolved) and its nets;
  2. checks that the netlist has the expected H-bridge topology and warns if not;
  3. draws the circuit with schemdraw (PNG and SVG).

Run:  python python/prototypes/circuit_description.py [output folder]
Needs: schemdraw (pip install schemdraw), matplotlib.

Only the LTspice symbols used in this schematic are known (res, cap, ind2, voltage,
diode and the project symbol MSC080SMB120B4). The drawing has a fixed layout; the
values and part names on it come from the files.
"""
from __future__ import annotations

import math
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SPICE = ROOT / "spice"

# Pin offsets of the built-in LTspice symbols at rotation R0 (x, y), in pin order.
BUILTIN_PINS = {
    "res": [(16, 16), (16, 96)],
    "cap": [(16, 0), (16, 64)],
    "ind2": [(16, 16), (16, 96)],
    "voltage": [(0, 16), (0, 96)],      # + then -
    "diode": [(16, 0), (16, 64)],       # anode then cathode
}
PIN_NAMES = {"voltage": ["+", "-"], "diode": ["A", "K"]}


# ------------------------------------------------------------------ reading
def read_asy_pins(path: Path):
    pins, names = [], []
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        p = line.split()
        if p[:1] == ["PIN"]:
            pins.append((int(p[1]), int(p[2])))
        elif p[:2] == ["PINATTR", "PinName"]:
            names.append(p[2])
    return pins, names


def rotate(x, y, rot):
    """LTspice symbol orientation: R0, R90, R180, R270 and mirrored M0 ... M270."""
    if rot.startswith("M"):
        x = -x
    for _ in range(int(rot[1:]) // 90):
        x, y = -y, x
    return x, y


def read_params(inc: Path, asc_text: str):
    """Values of .param names from the include file and the schematic text."""
    vals = {}
    lines = inc.read_text().splitlines()
    lines += [s for s in asc_text.replace("\\n", "\n").splitlines() if ".param" in s]
    for line in lines:
        line = line.split(";")[0].lstrip("!").strip()
        if not line.lower().startswith(".param"):
            continue
        for name, expr in re.findall(r"(\w+)\s*=\s*(\{[^}]*\}|\S+)", line[6:]):
            vals[name] = expr
    out = {}
    for _ in range(5):                       # resolve expressions that use other params
        for k, e in vals.items():
            try:
                out[k] = spice_value(e, out)
            except (ValueError, NameError, SyntaxError, ZeroDivisionError):
                pass
    return out


SUFFIX = {"f": 1e-15, "p": 1e-12, "n": 1e-9, "u": 1e-6, "µ": 1e-6, "m": 1e-3,
          "k": 1e3, "meg": 1e6, "g": 1e9, "t": 1e12}


def spice_value(s: str, params: dict):
    s = s.strip()
    if s.startswith("{") and s.endswith("}"):
        expr = s[1:-1]
        return float(eval(expr, {"__builtins__": {}, "max": max, "min": min, "sqrt": math.sqrt},
                          dict(params)))
    m = re.fullmatch(r"([-+]?[0-9.]+(?:e[-+]?\d+)?)(meg|[fpnuµmkgt])?\w*", s.lower())
    if not m:
        raise ValueError(s)
    return float(m.group(1)) * SUFFIX.get(m.group(2) or "", 1.0)


def eng(x: float, unit: str = "") -> str:
    if x == 0:
        return f"0 {unit}".strip()
    exp = int(math.floor(math.log10(abs(x)) / 3) * 3)
    exp = max(min(exp, 12), -15)
    pre = {-15: "f", -12: "p", -9: "n", -6: "µ", -3: "m", 0: "", 3: "k", 6: "M", 9: "G", 12: "T"}[exp]
    return f"{x / 10 ** exp:.3g} {pre}{unit}".strip()


def read_asc(path: Path):
    text = path.read_text(encoding="utf-8", errors="replace")
    wires, flags, syms, texts = [], [], [], []
    cur = None
    for line in text.splitlines():
        p = line.split()
        if not p:
            continue
        if p[0] == "WIRE":
            wires.append(tuple(map(int, p[1:5])))
        elif p[0] == "FLAG":
            flags.append((int(p[1]), int(p[2]), p[3]))
        elif p[0] == "SYMBOL":
            cur = {"type": p[1], "x": int(p[2]), "y": int(p[3]), "rot": p[4], "attr": {}}
            syms.append(cur)
        elif p[0] == "SYMATTR" and cur is not None:
            cur["attr"][p[1]] = line.split(None, 2)[2] if len(p) > 2 else ""
        elif p[0] == "TEXT":
            texts.append(line.split(None, 5)[-1])
    return text, wires, flags, syms, texts


def netlist(wires, flags, syms):
    """Connect pins, wires and net labels. Returns {instance: [(pin, net), ...]}."""
    asy_pins = {}
    for s in syms:
        if s["type"] not in BUILTIN_PINS and s["type"] not in asy_pins:
            asy_pins[s["type"]] = read_asy_pins(SPICE / f"{s['type']}.asy")
    parent = {}

    def find(a):
        parent.setdefault(a, a)
        while parent[a] != a:
            parent[a] = parent[parent[a]]
            a = parent[a]
        return a

    def union(a, b):
        parent[find(a)] = find(b)

    points = []
    for s in syms:
        offs, names = (BUILTIN_PINS[s["type"]], PIN_NAMES.get(s["type"], ["1", "2"])) \
            if s["type"] in BUILTIN_PINS else asy_pins[s["type"]]
        s["pins"] = [(s["x"] + rotate(ox, oy, s["rot"])[0], s["y"] + rotate(ox, oy, s["rot"])[1])
                     for ox, oy in offs]
        s["pin_names"] = names
        points += s["pins"]
    for x1, y1, x2, y2 in wires:
        union((x1, y1), (x2, y2))
        points += [(x1, y1), (x2, y2)]
    points += [(x, y) for x, y, _ in flags]
    for p in points:                         # a point on a wire segment joins that wire
        for x1, y1, x2, y2 in wires:
            on_v = x1 == x2 == p[0] and min(y1, y2) <= p[1] <= max(y1, y2)
            on_h = y1 == y2 == p[1] and min(x1, x2) <= p[0] <= max(x1, x2)
            if on_v or on_h:
                union(p, (x1, y1))
    names = defaultdict(set)
    for x, y, n in flags:
        names[find((x, y))].add(n.lower())
    auto, nets = {}, {}
    for s in syms:
        conn = []
        for pin, pt in zip(s["pin_names"], s["pins"]):
            root = find(pt)
            if names[root]:
                net = sorted(names[root])[0]
            else:
                net = auto.setdefault(root, f"n{len(auto) + 1:03d}")
            conn.append((pin, net))
        nets[s["attr"].get("InstName", "?")] = conn
    return nets


# ------------------------------------------------------------------ description
def describe(syms, nets, params):
    rows = []
    for s in syms:
        name = s["attr"].get("InstName", "?")
        raw = s["attr"].get("Value", "")
        val = raw
        if s["type"] in ("res", "cap", "ind2"):
            try:
                unit = {"res": "Ω", "cap": "F", "ind2": "H"}[s["type"]]
                val = eng(spice_value(raw, params), unit)
                if raw.startswith("{"):
                    val += f"  ({raw[1:-1]})"
            except (ValueError, NameError, SyntaxError):
                pass
        elif s["type"] == "voltage" and raw.upper().startswith("PULSE"):
            args = re.findall(r"\{([^}]*)\}|(\S+)", raw[raw.index("(") + 1: raw.rindex(")")])
            a = [x or y for x, y in args]
            try:
                v1, v2 = spice_value("{" + a[0] + "}", params), spice_value("{" + a[1] + "}", params)
                val = f"PULSE {v1:+g} V / {v2:+g} V, period {eng(spice_value('{' + a[6] + '}', params), 's')}"
            except (ValueError, NameError, SyntaxError, IndexError):
                pass
        elif s["type"] == "voltage":
            try:
                val = eng(spice_value(raw, params), "V") + (f"  ({raw[1:-1]})" if raw.startswith("{") else "")
            except (ValueError, NameError, SyntaxError):
                pass
        extra = s["attr"].get("SpiceLine", "")
        if s["type"] == "MSC080SMB120B4":
            val = val or "SiC MOSFET, subcircuit in HBridge_aging.lib"
            extra = s["attr"].get("Value2", "").replace("PARAMS: ", "")
        conn = ", ".join(f"{p}={n}" for p, n in nets[name])
        rows.append((name, s["type"], val, conn, extra))
    return sorted(rows, key=lambda r: (r[1], r[0]))


EXPECTED = {   # instance: {pin: net} of the H-bridge as documented in the README of spice/
    "U5": {"D": "vdc", "S2": "a"}, "U6": {"D": "a", "S2": "nbus"},
    "U7": {"D": "vdc", "S2": "b"}, "U8": {"D": "b", "S2": "nbus"},
    "D1": {"A": "a", "K": "vdc"}, "D2": {"A": "b", "K": "vdc"},
    "D3": {"A": "nbus", "K": "a"}, "D4": {"A": "nbus", "K": "b"},
}


def check_topology(nets):
    problems = []
    for inst, want in EXPECTED.items():
        if inst not in nets:
            problems.append(f"{inst} is missing")
            continue
        have = dict(nets[inst])
        for pin, net in want.items():
            if have.get(pin) != net:
                problems.append(f"{inst}.{pin} is on {have.get(pin)}, expected {net}")
    return problems


# ------------------------------------------------------------------ drawing
def draw(nets, params, rows, out: Path):
    """Fixed layout. Values, part names and gate levels come from the files."""
    import matplotlib
    matplotlib.use("Agg")
    import schemdraw
    import schemdraw.elements as elm

    val = {r[0]: r[2].split("  (")[0] for r in rows}
    p = params
    # MOSFET: (gate source, gate resistor, leg, Schottky diode)
    fet = {"U5": ("V7", "R7", "A", "D1"), "U6": ("V8", "R8", "A", "D3"),
           "U7": ("V9", "R9", "B", "D2"), "U8": ("V6", "R10", "B", "D4")}
    yT, yB, yM = 8.0, 0.0, 4.5                       # top bus, negative bus, switch node
    xA, xB = 10.0, 22.0                              # leg positions
    fs = 9

    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0, fontsize=fs)
        # ---- source side: V10, C1, R1, R2 (current sense), R11 to ground
        d += elm.Line().at((0, yB)).to((0, 3))
        d += elm.SourceV().at((0, 3)).up(2)
        d += elm.Label().at((-0.7, 4.0)).label(f"V10\n{val.get('V10', '')}\nRser 10 mΩ", halign="right")
        d += elm.Line().at((0, 5)).to((0, yT))
        for x, name, el in ((2.5, "C1", elm.Capacitor), (5.0, "R1", elm.Resistor)):
            d += elm.Line().at((x, yT)).to((x, 5))
            d += el().at((x, 5)).down(2).label(f"{name}\n{val.get(name, '')}", loc="bottom")
            d += elm.Line().at((x, 3)).to((x, yB))
            d += elm.Dot().at((x, yT))
            d += elm.Dot().at((x, yB))
        d += elm.Line().at((0, yT)).to((5.0, yT))
        d += elm.Resistor().at((5.0, yT)).to((7.5, yT)).label(f"R2 (sense)\n{val.get('R2', '')}")
        d += elm.Dot().at((7.5, yT)).label("vdc", loc="top")
        d += elm.Line().at((7.5, yT)).to((xB, yT))
        d += elm.Line().at((0, yB)).to((xB, yB))
        d += elm.Dot().at((1.2, yB))
        d += elm.Label().at((3.6, yB - 0.45)).label("NBUS", fontsize=fs)
        d += elm.Resistor().at((1.2, yB)).down(1.2).label(f"R11 {val.get('R11', '')}", loc="bottom")
        d += elm.Ground()

        # ---- the two legs
        def device(x, y_drain, u):
            vs, rg, leg, dio = fet[u]
            q = elm.NFet(bulk=False).theta(0).at((x, y_drain)).anchor("drain")   # gate on the right
            d.add(q)
            d.add(elm.Label().at((x + 0.35, y_drain + 0.25)).label(u, loc="right", fontsize=fs))
            gx, gy = q.absanchors["gate"]
            d.add(elm.Resistor().at((gx, gy)).right(1.4).label(f"{rg} {val.get(rg, '')}",
                                                               fontsize=fs - 1))
            on, off = p.get("VGS_ON_" + leg, float("nan")), p.get("VGS_OFF_" + leg, float("nan"))
            d.add(elm.Dot(open=True))
            d.add(elm.Label().at((gx + 1.55, gy)).label(f"{vs}: {on:+g}/{off:+g} V\n(to Kelvin source)",
                                                        loc="right", fontsize=fs - 1))
            # antiparallel Schottky diode on the left, cathode to the drain
            xd = x - 1.0
            d.add(elm.Line().at((x, y_drain)).to((xd, y_drain)))
            d.add(elm.Line().at((x, y_drain - 1.5)).to((xd, y_drain - 1.5)))
            d.add(elm.Schottky().at((xd, y_drain - 1.5)).to((xd, y_drain))
                  .label(dio, loc="bottom", fontsize=fs - 1))

        for x, hi, lo, node in ((xA, "U5", "U6", "A"), (xB, "U7", "U8", "B")):
            d += elm.Line().at((x, yT)).to((x, 7.0))
            device(x, 7.0, hi)
            d += elm.Line().at((x, 5.5)).to((x, 3.5))
            d += elm.Dot().at((x, yM)).label(node, loc="right", ofst=(0.1, 0.25))
            device(x, 3.5, lo)
            d += elm.Line().at((x, 2.0)).to((x, yB))
            d += elm.Dot().at((x, yT))
            d += elm.Dot().at((x, yB))

        # ---- load between A and B: L1 in series with L2 || R13
        d += elm.Line().at((xA, yM)).to((xA + 5.0, yM))
        d += elm.Inductor2().at((xA + 5.0, yM)).to((xA + 7.0, yM)).label(f"L1\n{val.get('L1', '')}")
        d += elm.Dot().at((xA + 7.0, yM))
        d += elm.Inductor2().at((xA + 7.0, yM)).to((xA + 9.0, yM)).label(f"L2\n{val.get('L2', '')}")
        d += elm.Dot().at((xA + 9.0, yM))
        d += elm.Line().at((xA + 9.0, yM)).to((xB, yM))
        d += elm.Line().at((xA + 7.0, yM)).to((xA + 7.0, yM - 0.9))
        d += elm.Resistor().at((xA + 7.0, yM - 0.9)).to((xA + 9.0, yM - 0.9)).label(
            f"R13 {val.get('R13', '')}", loc="bottom")
        d += elm.Line().at((xA + 9.0, yM - 0.9)).to((xA + 9.0, yM))

        f = 1 / p["t_sw"] if "t_sw" in p else float("nan")
        d += elm.Label().at((xB / 2, yT + 1.6)).label(
            f"H-bridge model, spice/HBridge_aging.asc:  bus {eng(p.get('V_BUS', float('nan')), 'V')},  "
            f"f = {eng(f, 'Hz')},  dead time {eng(p.get('t_dead', float('nan')), 's')},  "
            f"Schottky T_j = {p.get('TJ_SBD', float('nan')):g} °C", fontsize=fs + 1)
        out.mkdir(parents=True, exist_ok=True)
        d.save(str(out / "hbridge_circuit.svg"))
        d.save(str(out / "hbridge_circuit.png"), dpi=200)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("circuit_description")
    text, wires, flags, syms, texts = read_asc(SPICE / "HBridge_aging.asc")
    params = read_params(SPICE / "matlab_params.inc", text)
    nets = netlist(wires, flags, syms)
    rows = describe(syms, nets, params)

    print("Circuit of spice/HBridge_aging.asc with the values of spice/matlab_params.inc\n")
    w = max(len(r[2]) for r in rows)
    print(f"{'Part':<5} {'Type':<15} {'Value':<{w}}  Nets")
    for name, typ, value, conn, extra in rows:
        print(f"{name:<5} {typ:<15} {value:<{w}}  {conn}")
        if extra:
            print(f"{'':<22}{extra}")
    net_parts = defaultdict(list)
    for inst, conn in nets.items():
        for pin, net in conn:
            net_parts[net].append(f"{inst}.{pin}")
    print("\nNets")
    for net in sorted(net_parts):
        print(f"  {net:<6} {', '.join(sorted(net_parts[net]))}")
    print("\nDirectives in the schematic")
    for t in texts:
        if t.startswith("!"):
            for line in t[1:].split("\\n"):
                print("  " + line)
    probs = check_topology(nets)
    print("\nTopology check: " + ("OK" if not probs else "; ".join(probs)))
    draw(nets, params, rows, out)
    print(f"\nDrawing written to {out / 'hbridge_circuit.png'} and .svg")


if __name__ == "__main__":
    main()
