# Figures

| File | Contents | How to make it again |
|---|---|---|
| `hbridge_circuit.pdf`, `.svg`, `.png` | Circuit of the LTspice model `spice/HBridge_aging.asc`: four MSC080SMB120B4 MOSFETs with antiparallel Schottky diodes, the gate sources and resistors of each leg, the DC link and the stand-in load. IEEE double-column width (7.16 in), no title. PNG at 300 dpi. | `python python/prototypes/circuit_description.py` |

The drawing reads its part values, gate levels and bus voltage from `spice/HBridge_aging.asc` and `spice/matlab_params.inc`. Run the script again after a change to either file. The model still contains parts that differ from PCB048 Rev A (R1 and the stand-in load; see A04 and A42 in `docs/assumptions.md`).
