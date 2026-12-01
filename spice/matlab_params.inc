* matlab_params.inc
* MATLAB rewrites this file before each run. These are the default values.

* Timing (s)
.param t_sw=10e-6 t_dead=0.25e-6 t_ps=0 t_rf=10e-9
* Gate levels (V) and external gate resistors (Ohm) of leg A (U5, U6) and leg B (U7, U8)
.param VGS_ON_A=20 VGS_OFF_A=-8 RG_A=2.2
.param VGS_ON_B=18 VGS_OFF_B=-5 RG_B=2.2
* Schottky diodes D1 to D4 [A46, A47]: NOT in the schematic since 2026-12-01 (removed
* until the convergence problem is solved). These values are kept for their return.
.param TJ_SBD=100 LPKG_SBD=5e-9
* DC bus (V)
.param V_BUS=960
* Load inductances (H)
.param L_1=100e-6 L_2=33e-6
* Transient: stop time, start of saved data, maximum step (s)
.param t_stop=230e-6 t_save=180e-6 t_max=1e-9

* U5
.param TJ_U5=27 DVTO_U5=0 KP0_U5=1 KILIM_U5=1 DKD22_U5=0 RDRIFT_U5=0 RSPKG_U5=0
* U6
.param TJ_U6=27 DVTO_U6=0 KP0_U6=1 KILIM_U6=1 DKD22_U6=0 RDRIFT_U6=0 RSPKG_U6=0
* U7
.param TJ_U7=27 DVTO_U7=0 KP0_U7=1 KILIM_U7=1 DKD22_U7=0 RDRIFT_U7=0 RSPKG_U7=0
* U8
.param TJ_U8=27 DVTO_U8=0 KP0_U8=1 KILIM_U8=1 DKD22_U8=0 RDRIFT_U8=0 RSPKG_U8=0
