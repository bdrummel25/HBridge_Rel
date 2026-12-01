# Framework functions

The closed-loop functions. `docs/kickoff_review.md` section 4.2 describes the design.

| Group | Functions |
|---|---|
| Circuit and devices | `hbridgeCircuit`, `deviceState`, `hbridgeParams`, `hbridgeNets`, `hbridgePassiveValues` |
| One simulation | `hbridgeSimulate`, `hbridgeRunSummary`, `hbridgeStress`, `hbridgePassives` |
| Degradation | `degradationLaws`, `damageRates`, `gsiShift`, `agingStep`, `applyDamage`, `checkEndOfLife` |
| Loops | `thermalSolve`, `agingRun` |
| Output | `agingData` (matrices from the history), `agingExport` (results files), `agingFigures` (publication figures, MATLAB only) |
