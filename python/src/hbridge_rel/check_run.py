"""Check an HBridge_aging.raw file: load current, offset, losses, ZVS and diode conduction.

Usage: python -m hbridge_rel.check_run path/to/HBridge_aging.raw [t_sw]
"""

from __future__ import annotations

import sys

import numpy as np

from hbridge_rel.ltspice_raw import RawFile, read_raw

# Drain, gate, Kelvin source and power source nets of each device.
DEVICES = {
    5: ("vdc", "g5", "s5", "a"),
    6: ("a", "g6", "s6", "nbus"),
    7: ("vdc", "g7", "s7", "b"),
    8: ("b", "g8", "s8", "nbus"),
}
# Pin names of the current library, then the numeric port names of the first version.
PIN_SETS = [("D", "G", "S1", "S2"), ("42", "221", "224", "321")]
VTH_SPLIT = 2.0  # V; reverse current with Vgs below this counts as body-diode current


def _avg(t, x, m=None):
    if m is None:
        m = np.ones_like(t, bool)
    return np.trapezoid(x[m], t[m]) / (t[m][-1] - t[m][0])


def _pin_current(r: RawFile, u: int, k: int) -> np.ndarray:
    for pins in PIN_SETS:
        try:
            return r.trace(f"Ix(u{u}:{pins[k]})")
        except KeyError:
            continue
    raise KeyError(f"No pin current found for U{u}")


def check(path: str, t_sw: float = 10e-6) -> None:
    r = read_raw(path)
    t = r.time
    v = lambda n: r.trace(f"V({n})")
    n_per = int(round((t[-1] - t[0]) / t_sw))
    print(f"Window {t[0]*1e6:.3f} to {t[-1]*1e6:.3f} us, {n_per} periods, {len(t)} points")

    il1 = r.trace("I(L1)")
    print(f"I(L1): min {il1.min():.3f} A, max {il1.max():.3f} A, mean {_avg(t, il1):.3f} A")
    for k in range(n_per):
        m = (t >= t[0] + k * t_sw) & (t <= t[0] + (k + 1) * t_sw)
        print(f"  period {k}: mean I(L1) {_avg(t, il1, m):.4f} A")
    vab = v("a") - v("b")

    p_dev = 0.0
    for u, nets in DEVICES.items():
        i = [_pin_current(r, u, k) for k in range(4)]
        p = sum(v(n) * ik for n, ik in zip(nets, i))
        P = _avg(t, p)
        p_dev += P
        vds = v(nets[0]) - v(nets[3])
        vgs = v(nets[1]) - v(nets[2])
        idd = i[0]
        diode = (idd < -0.05) & (vgs < VTH_SPLIT)
        ch3 = (idd < -0.05) & (vgs >= VTH_SPLIT)
        on = np.where((vgs[:-1] < VTH_SPLIT) & (vgs[1:] >= VTH_SPLIT))[0]
        off = np.where((vgs[:-1] >= VTH_SPLIT) & (vgs[1:] < VTH_SPLIT))[0]
        print(f"U{u}: P = {P:.3f} W, Vds {vds.min():.1f} to {vds.max():.1f} V, "
              f"Vgs {vgs.min():.2f} to {vgs.max():.2f} V, Id {idd.min():.2f} to {idd.max():.2f} A")
        print(f"     per period: diode {np.trapezoid(diode * 1.0, t) / n_per * 1e9:.0f} ns, "
              f"{np.trapezoid(-idd * diode, t) / n_per * 1e9:.0f} nC; "
              f"reverse channel {np.trapezoid(ch3 * 1.0, t) / n_per * 1e9:.0f} ns")
        print("     turn-on  (Vds, Id): " + ", ".join(f"{vds[j]:.1f} V {idd[j]:.2f} A" for j in on))
        print("     turn-off (Id):      " + ", ".join(f"{idd[j]:.2f} A" for j in off))

    p_in = _avg(t, v("vdc") * r.trace("I(R2)"))
    p_out = _avg(t, -vab * il1)
    print(f"Pin {p_in:.2f} W, Pout {p_out:.2f} W, Pin - Pout {p_in - p_out:.3f} W, "
          f"sum of device losses {p_dev:.3f} W (includes gate-drive power)")


if __name__ == "__main__":
    check(sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 10e-6)
