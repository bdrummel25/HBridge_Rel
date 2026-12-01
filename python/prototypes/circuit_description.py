"""Describe the circuit of spice/HBridge_aging.asc: parts, values, nets and a drawing.

The script reads the schematic and matlab_params.inc, so the description follows
the schematic. It does three things:
  1. prints a table of every part with its value (parameters resolved) and its nets;
  2. checks that the netlist has the expected H-bridge topology and warns if not;
  3. draws the circuit with schemdraw for publication (PDF, SVG and PNG at 300 dpi,
     IEEE double-column width, no title).

Run:  python python/prototypes/circuit_description.py [output folder]
      (default output folder: docs/figures)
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
        if inst.startswith("D") and inst not in nets:
            continue                          # the Schottky diodes are optional (A46)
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
    """Publication drawing: IEEE double-column width (7.16 in), 7 pt text, no title.

    Fixed layout. Part names, values, gate levels and the bus voltage come from
    the files. Saved as PDF (vector), SVG and PNG (300 dpi).
    """
    import matplotlib
    matplotlib.use("Agg")
    matplotlib.rcParams["font.family"] = "sans-serif"
    matplotlib.rcParams["font.sans-serif"] = ["Arial", "Helvetica", "DejaVu Sans"]
    matplotlib.rcParams["svg.fonttype"] = "none"
    matplotlib.rcParams["pdf.fonttype"] = 42
    import schemdraw
    import schemdraw.elements as elm

    val = {r[0]: r[2].split("  (")[0] for r in rows}
    p = params
    minus = lambda s: s.replace("-", "\u2212")       # typographic minus sign
    # MOSFET: (gate source, gate resistor, leg, Schottky diode, Kelvin net)
    fet = {"U5": ("V7", "R7", "A", "D1", "S5"), "U6": ("V8", "R8", "A", "D3", "S6"),
           "U7": ("V9", "R9", "B", "D2", "S7"), "U8": ("V6", "R10", "B", "D4", "S8")}
    yT, yB, yM = 8.0, 0.0, 4.5                       # top bus, negative bus, switch node
    xA, xB = 9.0, 20.0                               # leg positions
    width_units = 27.5                               # drawing extent incl. labels
    fs = 7

    with schemdraw.Drawing(show=False) as d:
        d.config(unit=2.0, fontsize=fs, lw=0.9, inches_per_unit=7.16 / width_units, margin=0.2)
        # ---- source side: V10, C1, R1, R2 (current sense), R11 to ground
        d += elm.Line().at((0, yB)).to((0, 3))
        d += elm.SourceV().theta(90).at((0, 3)).to((0, 5))
        d += elm.Label().at((-0.55, 4.0)).label(f"V10\n{val.get('V10', '')}\n10 m\u03a9", halign="right")
        d += elm.Line().at((0, 5)).to((0, yT))
        for x, name, el in ((2.2, "C1", elm.Capacitor), (4.2, "R1", elm.Resistor)):
            d += elm.Line().at((x, yT)).to((x, 5))
            d += el().at((x, 5)).to((x, 3)).label(f"{name}\n{val.get(name, '')}", loc="bottom")
            d += elm.Line().at((x, 3)).to((x, yB))
            d += elm.Dot(radius=0.08).at((x, yT))
            d += elm.Dot(radius=0.08).at((x, yB))
        d += elm.Line().at((0, yT)).to((4.2, yT))
        d += elm.Resistor().at((4.2, yT)).to((6.4, yT)).label(f"R2\n{val.get('R2', '')}")
        d += elm.Line().at((6.4, yT)).to((xB, yT))
        d += elm.Label().at((6.6, yT + 0.3)).label("vdc", halign="left", fontsize=fs)
        d += elm.Line().at((0, yB)).to((xB, yB))
        d += elm.Label().at((6.6, yB - 0.35)).label("NBUS", halign="left", fontsize=fs)
        d += elm.Dot(radius=0.08).at((1.0, yB))
        d += elm.Resistor().at((1.0, yB)).to((1.0, yB - 1.4)).label(f"R11 {val.get('R11', '')}", loc="bottom")
        d += elm.Ground().at((1.0, yB - 1.4))

        # ---- one MOSFET with its Schottky diode and gate loop
        def device(x, y_drain, u):
            vs, rg, leg, dio, ks = fet[u]
            q = elm.NFet(bulk=False).theta(0).at((x, y_drain)).anchor("drain")   # gate on the right
            d.add(q)
            gx, gy = q.absanchors["gate"]
            sx, sy = q.absanchors["source"]
            d.add(elm.Label().at((x + 0.25, y_drain + 0.3)).label(u, halign="left", fontsize=fs))
            # gate resistor and gate source, returned to the Kelvin source
            xr = gx + 1.3
            d.add(elm.Resistor().at((gx, gy)).to((xr, gy)).label(f"{rg} {val.get(rg, '')}", fontsize=fs))
            xs = xr + 0.35                             # gate source, with short leads
            yk = sy - 0.45                             # Kelvin tap on the source lead
            d.add(elm.Line().at((xr, gy)).to((xs, gy)))
            d.add(elm.SourceSquare().theta(-90).at((xs, gy)).to((xs, yk)))
            xr = xs
            on, off = p.get("VGS_ON_" + leg, float("nan")), p.get("VGS_OFF_" + leg, float("nan"))
            d.add(elm.Label().at((xr + 0.6, (gy + yk) / 2)).label(minus(f"{vs}\n{on:+g}/{off:+g} V"),
                                                                  halign="left", fontsize=fs))
            d.add(elm.Line().at((xr, yk)).to((x, yk)))
            d.add(elm.Dot(radius=0.06).at((x, yk)))
            # antiparallel Schottky diode on the left, cathode to the drain (if in the schematic)
            if dio not in nets:
                return sy
            xd = x - 1.0
            d.add(elm.Line().at((x, y_drain)).to((xd, y_drain)))
            d.add(elm.Line().at((x, sy)).to((xd, sy)))
            d.add(elm.Schottky().theta(90).at((xd, sy)).to((xd, y_drain)))
            d.add(elm.Label().at((xd - 0.35, (sy + y_drain) / 2)).label(dio, halign="right", fontsize=fs))
            return sy

        for x, hi, lo, node in ((xA, "U5", "U6", "A"), (xB, "U7", "U8", "B")):
            d += elm.Line().at((x, yT)).to((x, 7.0))
            s_hi = device(x, 7.0, hi)
            d += elm.Line().at((x, s_hi)).to((x, 3.5))
            d += elm.Dot(radius=0.08).at((x, yM))
            d += elm.Label().at((x - 0.25, yM + 0.3)).label(node, halign="right", fontsize=fs)
            s_lo = device(x, 3.5, lo)
            d += elm.Line().at((x, s_lo)).to((x, yB))
            d += elm.Dot(radius=0.08).at((x, yT))
            d += elm.Dot(radius=0.08).at((x, yB))

        # ---- load between A and B: L1 in series with L2 || R13
        x1, x2, x3 = xA + 5.8, xA + 7.3, xA + 8.7
        d += elm.Line().at((xA, yM)).to((x1, yM))
        d += elm.Inductor2(loops=3).at((x1, yM)).to((x2, yM)).label(f"L1\n{val.get('L1', '')}")
        d += elm.Dot(radius=0.08).at((x2, yM))
        d += elm.Inductor2(loops=3).at((x2, yM)).to((x3, yM)).label(f"L2\n{val.get('L2', '')}")
        d += elm.Dot(radius=0.08).at((x3, yM))
        d += elm.Line().at((x3, yM)).to((xB, yM))
        d += elm.Line().at((x2, yM)).to((x2, yM - 0.8))
        d += elm.Resistor().at((x2, yM - 0.8)).to((x3, yM - 0.8)).label(f"R13\n{val.get('R13', '')}",
                                                                          loc="bottom")
        d += elm.Line().at((x3, yM - 0.8)).to((x3, yM))

        out.mkdir(parents=True, exist_ok=True)
        for ext, kw in (("pdf", {}), ("svg", {}), ("png", {"dpi": 300})):
            d.save(str(out / f"hbridge_circuit.{ext}"), transparent=False, **kw)


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "docs" / "figures"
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
    print(f"\nDrawing written to {out}: hbridge_circuit.pdf, .svg and .png")


if __name__ == "__main__":
    main()
