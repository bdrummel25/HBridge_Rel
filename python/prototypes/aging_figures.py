"""Prototype of the publication figures for run_aging.m, with dummy data.

The data follow the form of the present assumed laws (docs/assumptions.md) at the
operating point of 2026-12-01: leg A (U5, U6) at +20/-8 V, leg B (U7, U8) at
+18/-5 V, 960 V, Tj = 175 degC. They are not simulation results.

Run:  python python/prototypes/aging_figures.py [output folder]
The folder layout matches the planned MATLAB output:
    <out>/figures/*.png (300 dpi) and *.pdf (vector)
"""
from __future__ import annotations

import sys
from pathlib import Path

import matplotlib as mpl
import matplotlib.pyplot as plt
import numpy as np

# ---------------------------------------------------------------- style
# IEEE column widths (in). Sizes in points.
COL1, COL2 = 3.5, 7.16
INK, INK2, GRID = "#191919", "#666666", "#e3e3e3"
LEG = {"A": "#257de0", "B": "#f47230"}            # leg A accelerated, leg B reference
DEV = {                                           # colour by leg, line and marker by side
    "U5": dict(color=LEG["A"], ls="-", marker="o", label="U5 (A, high)"),
    "U6": dict(color=LEG["A"], ls="--", marker="s", label="U6 (A, low)"),
    "U7": dict(color=LEG["B"], ls="-", marker="o", label="U7 (B, high)"),
    "U8": dict(color=LEG["B"], ls="--", marker="s", label="U8 (B, low)"),
}
MECH = {                                          # validated all-pairs (light surface)
    "PBTI": "#6a4ce2", "GSI": "#00b894", "NBTI": "#ec4647", "Off-state": "#f2a600",
}
T0 = 0.1                                          # h: where t = 0 is drawn on the log axis (reset: t1/3)
T1 = 0.3                                          # h: first time point after t = 0 (reset from data)

mpl.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Arial", "Helvetica", "DejaVu Sans"],
    "font.size": 8, "axes.labelsize": 8, "axes.titlesize": 8,
    "xtick.labelsize": 7, "ytick.labelsize": 7, "legend.fontsize": 7,
    "axes.edgecolor": INK2, "axes.labelcolor": INK, "text.color": INK,
    "xtick.color": INK2, "ytick.color": INK2,
    "axes.linewidth": 0.6, "xtick.major.width": 0.6, "ytick.major.width": 0.6,
    "xtick.minor.width": 0.4, "xtick.direction": "out", "ytick.direction": "out",
    "axes.spines.top": False, "axes.spines.right": False,
    "axes.grid": True, "axes.grid.axis": "y", "grid.color": GRID, "grid.linewidth": 0.5,
    "lines.linewidth": 1.2, "lines.markersize": 3.5,
    "legend.frameon": False, "savefig.dpi": 300, "savefig.bbox": "tight",
    "pdf.fonttype": 42,                           # editable text in the PDF
})


# ---------------------------------------------------------------- dummy data
def dummy_history():
    """Time points like the adaptive step of agingRun, and device states."""
    t = np.array([0, 2.8, 8.3, 18.3, 36, 66, 124, 194, 278, 378, 498, 644, 825, 1055, 1365,
                  1820, 2616, 3616, 4616, 5616, 6616, 7616, 8616, 9616, 10000], float)
    gate = {"U5": (20, -8.85), "U6": (20, -8.85), "U7": (18, -5.87), "U8": (18, -5.87)}
    f, nchar, beta = 1e5, 3e11, 0.8
    rng = np.random.default_rng(3)
    dev = {}
    for name, (von, vmin) in gate.items():
        th = t * 3600
        pbti = 0.230 * np.exp(0.1 * (von - 18)) ** 0.1 * (th / 3.6e6) ** 0.1
        nbti = -0.048 * np.exp(0.1 * (abs(vmin) - 5)) ** 0.1 * (th / 3.6e6) ** 0.1
        off = -0.056 * (th / 3.6e6) ** 0.1
        gsi = 0.025 * (-3 - vmin) * (1 - np.exp(-((f * th) / nchar) ** beta))
        net = pbti + nbti + off + gsi
        p0 = 7.38 if name in ("U5", "U6") else 7.92
        P = p0 * (1 + 0.04 * net) + rng.normal(0, 0.004, t.size)
        tj = 175 + (P - P[0]) * 1.5
        dev[name] = dict(PBTI=pbti, NBTI=nbti, **{"Off-state": off}, GSI=gsi, dVTO=net, P=P, TJ=tj)
    # passive parts: value at each time point
    drift = dev["U5"]["dVTO"] / dev["U5"]["dVTO"][-1]
    pas = {
        ("L1", "Ipk", "A"): 18.04 * (1 + 0.0010 * drift),
        ("L1", "Irms", "A"): 10.41 * (1 + 0.0006 * drift),
        ("L1", "Vpk", "V"): 1388 * (1 + 0.0002 * drift),
        ("L2", "Ipk", "A"): 17.6 * (1 + 0.0010 * drift),
        ("R13", "Pavg", "W"): 271 * (1 - 0.0008 * drift),
        ("C1", "Irms", "A"): 8.95 * (1 + 0.0012 * drift),
        ("C1", "Vpp", "V"): 0.071 * (1 + 0.0015 * drift),
        ("V10", "Pavg", "W"): 5214 * (1 + 0.0003 * drift),
        ("R7", "Pavg", "W"): 0.021 * (1 + 0.004 * drift),
        ("R9", "Pavg", "W"): 0.017 * (1 + 0.003 * drift),
        ("A", "dvdt1090", "V/ns"): 152 * (1 - 0.0005 * drift),
        ("B", "dvdt1090", "V/ns"): 151 * (1 - 0.0004 * drift),
        ("A", "Vpk", "V"): 969.5 * (1 + 0.00005 * drift),
    }
    return t, dev, pas


# ---------------------------------------------------------------- helpers
def log_time_axis(ax, tmax):
    """Log time axis that also shows t = 0. t = 0 sits at T0 = t1/3 behind a break mark."""
    ax.set_xscale("log")
    ax.set_xlim(T0 * 0.8, tmax * 1.25)
    ticks = [T0] + [10.0 ** k for k in range(int(np.ceil(np.log10(2 * T0))), int(np.log10(tmax)) + 1)]
    ax.set_xticks(ticks)
    ax.set_xticklabels(["0"] + [f"{v:g}" for v in ticks[1:]])
    ax.xaxis.set_minor_locator(mpl.ticker.LogLocator(subs=np.arange(2, 10), numticks=20))
    ax.xaxis.set_minor_formatter(mpl.ticker.NullFormatter())
    # break mark between t = 0 and the first decade
    xb = np.sqrt(T0 * T1)
    kw = dict(transform=ax.get_xaxis_transform(), color=INK2, lw=0.6, clip_on=False)
    for dx in (-0.06, 0.06):
        xx = xb * 10 ** dx
        ax.plot([xx / 1.06, xx * 1.06], [-0.025, 0.025], **kw)


def tx(t):
    return np.maximum(t, T0)


def plot_t(ax, t, y, marker=None, **kw):
    """Plot against the log time axis. The line starts at the first t > 0, and the
    pristine value at t = 0 is a separate marker, so no line crosses the break."""
    pos = t > 0
    (h,) = ax.plot(t[pos], y[pos], marker=marker, **kw)
    m0 = marker or "o"
    ax.plot([T0], [y[~pos][0]], marker=m0, ls="none", color=h.get_color(),
            ms=kw.get("ms", 3.5), mfc=kw.get("mfc", h.get_color()), mew=kw.get("mew", 0.8))
    return h


def panel_letter(ax, s):
    ax.text(-0.16, 1.04, f"({s})", transform=ax.transAxes, fontweight="bold", va="bottom")


def label_end(ax, x, y, text, color, dy=0.0):
    ax.annotate(text, (x, y), xytext=(4, dy), textcoords="offset points",
                va="center", ha="left", color=INK, fontsize=7)
    ax.plot([x], [y], marker="o", ms=3, color=color, clip_on=False)


def save(fig, out, name):
    fig.savefig(out / f"{name}.png")
    fig.savefig(out / f"{name}.pdf")
    plt.close(fig)


# ---------------------------------------------------------------- figures
def fig_devices(t, dev, out):
    """Fig. 1: threshold shift, loss and junction temperature of the four devices."""
    fig, axs = plt.subplots(3, 1, figsize=(COL1, 4.6), sharex=True,
                            gridspec_kw=dict(hspace=0.25))
    rows = [("dVTO", r"$\Delta V_{TO}$ (V)"), ("P", "Loss $P$ (W)"), ("TJ", r"$T_j$ ($^\circ$C)")]
    for ax, (key, ylab), letter in zip(axs, rows, "abc"):
        for name, st in DEV.items():
            plot_t(ax, t, dev[name][key], color=st["color"], ls=st["ls"], marker=st["marker"],
                   mfc="white", mew=0.8, label=st["label"])
        ax.set_ylabel(ylab)
        panel_letter(ax, letter)
        log_time_axis(ax, t[-1])
    axs[0].axhline(0.4, color=INK2, lw=0.6, ls=":")
    axs[0].text(T0, 0.405, "end-of-life limit 0.4 V", color=INK2, fontsize=6.5, va="bottom")
    axs[0].set_ylim(0, 0.45)
    axs[2].set_ylim(174, 177)
    axs[-1].set_xlabel("Stress time (h)")
    axs[0].legend(ncol=2, loc="upper left", bbox_to_anchor=(0, 1.42), handlelength=2.6,
                  columnspacing=1.0)
    save(fig, out, "fig1_devices")


def fig_mechanisms(t, dev, out):
    """Fig. 2: contribution of each mechanism to the threshold shift, one panel per leg."""
    fig, axs = plt.subplots(1, 2, figsize=(COL2, 2.5), sharey=True,
                            gridspec_kw=dict(wspace=0.35))
    for ax, name, letter, title in zip(axs, ["U5", "U7"], "ab",
                                       ["U5, leg A (+20 / $-$8 V)", "U7, leg B (+18 / $-$5 V)"]):
        d = dev[name]
        ax.axhline(0, color=INK2, lw=0.6)
        ends = []
        for mech, c in MECH.items():
            plot_t(ax, t, d[mech], color=c)
            ends.append((d[mech][-1], mech, c))
        plot_t(ax, t, d["dVTO"], color=INK, lw=1.8)
        ends.append((d["dVTO"][-1], "Net", INK))
        # direct labels at the right end, spread so that they do not overlap
        ends.sort()
        ys = [e[0] for e in ends]
        for k in range(1, len(ys)):
            ys[k] = max(ys[k], ys[k - 1] + 0.028)
        for (y0, lab, c), y in zip(ends, ys):
            ax.annotate(lab, (t[-1], y0), xytext=(t[-1] * 1.5, y), textcoords="data",
                        va="center", fontsize=7, color=INK,
                        arrowprops=dict(arrowstyle="-", color=c, lw=0.6))
        ax.set_title(title, loc="left")
        log_time_axis(ax, t[-1])
        ax.set_xlim(T0 * 0.8, t[-1] * 1.3)
        ax.set_xlabel("Stress time (h)")
        panel_letter(ax, letter)
    axs[0].set_ylabel(r"Contribution to $\Delta V_{TO}$ (V)")
    fig.legend([plt.Line2D([], [], color=c) for c in MECH.values()] +
               [plt.Line2D([], [], color=INK, lw=1.8)],
               list(MECH) + ["Net"], ncol=5, loc="upper center", bbox_to_anchor=(0.5, 1.07))
    save(fig, out, "fig2_mechanisms")


def fig_passive_change(pas, out):
    """Fig. 3: change of each passive-part quantity from t = 0 to the end of the run."""
    items = sorted(pas.items(), key=lambda kv: (kv[1][-1] - kv[1][0]) / abs(kv[1][0]))
    qn = {"Ipk": "peak current", "Irms": "RMS current", "Vpk": "peak voltage",
          "Vpp": "ripple voltage", "Pavg": "power", "dvdt1090": "dV/dt (10-90 %)"}
    lab = [f"{p} {qn[q]}" for (p, q, u), _ in items]
    chg = np.array([100 * (v[-1] - v[0]) / abs(v[0]) for _, v in items])
    fig, ax = plt.subplots(figsize=(COL1, 2.9))
    y = np.arange(len(items))
    ax.axvline(0, color=INK2, lw=0.6)
    ax.hlines(y, 0, chg, color=GRID, lw=1.0)
    ax.plot(chg, y, "o", color=LEG["A"], ms=4.5, mec="white", mew=0.8)
    ax.set_yticks(y, lab)
    ax.grid(axis="y", visible=False)
    ax.grid(axis="x", color=GRID, lw=0.5)
    ax.set_xlabel("Change from $t = 0$ to 10 000 h (%)")
    for yi, c in zip(y, chg):
        ax.text(c + (0.02 if c >= 0 else -0.02), yi, f"{c:+.2f}", va="center",
                ha="left" if c >= 0 else "right", fontsize=6.5, color=INK2)
    lim = max(abs(chg)) * 1.6
    ax.set_xlim(-lim, lim)
    save(fig, out, "fig3_passive_change")


def fig_passive_time(t, pas, out):
    """Fig. 4: selected passive-part quantities against time, in their own units."""
    sel = [("L1", "Ipk", "A"), ("C1", "Irms", "A"), ("R13", "Pavg", "W"), ("A", "dvdt1090", "V/ns")]
    names = {"Ipk": "peak current", "Irms": "RMS current", "Pavg": "power",
             "dvdt1090": "switch-node dV/dt (10-90 %)"}
    fig, axs = plt.subplots(2, 2, figsize=(COL2, 3.6), sharex=True,
                            gridspec_kw=dict(hspace=0.45, wspace=0.35))
    for ax, key, letter in zip(axs.flat, sel, "abcd"):
        v = pas[key]
        plot_t(ax, t, v, color=INK, marker="o", mfc="white", mew=0.8)
        ax.set_title(f"{key[0]} {names[key[1]]}", loc="left")
        ax.set_ylabel(key[2])
        span = max(abs(v[0]) * 0.01, np.ptp(v) * 1.5)      # at least +-0.5 % of the value
        ax.set_ylim(v[0] - span / 2, v[0] + span / 2)
        ax.yaxis.set_major_formatter(mpl.ticker.FormatStrFormatter("%.4g"))
        log_time_axis(ax, t[-1])
        panel_letter(ax, letter)
    for ax in axs[-1]:
        ax.set_xlabel("Stress time (h)")
    save(fig, out, "fig4_passive_time")


def main():
    global T0, T1
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("aging_prototype")
    figs = out / "figures"
    figs.mkdir(parents=True, exist_ok=True)
    t, dev, pas = dummy_history()
    T1 = t[t > 0].min()
    T0 = T1 / 3
    fig_devices(t, dev, figs)
    fig_mechanisms(t, dev, figs)
    fig_passive_change(pas, figs)
    fig_passive_time(t, pas, figs)
    print(f"Figures written to {figs}")


if __name__ == "__main__":
    main()
