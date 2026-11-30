* matlab_params.inc
* MATLAB rewrites this file before each run. These are the default values.

* Timing (s)
.param t_sw=10e-6 t_dead=0.25e-6 t_ps=0 t_rf=10e-9
* Gate levels (V)
.param VGS_ON=10 VGS_OFF=-5
* Initial load currents (A), positive from B to A. Steady state for t_ps=0 and 800 V.
.param IL1_0=3.76 IL2_0=3.31
* Transient: stop time, start of saved data, maximum step (s)
.param t_stop=200e-6 t_save=180e-6 t_max=1e-9

* U5
.param TJ_U5=27 DVTO_U5=0 KP0_U5=1 KILIM_U5=1 DKD22_U5=0 RDRIFT_U5=0 RSPKG_U5=0
* U6
.param TJ_U6=27 DVTO_U6=0 KP0_U6=1 KILIM_U6=1 DKD22_U6=0 RDRIFT_U6=0 RSPKG_U6=0
* U7
.param TJ_U7=27 DVTO_U7=0 KP0_U7=1 KILIM_U7=1 DKD22_U7=0 RDRIFT_U7=0 RSPKG_U7=0
* U8
.param TJ_U8=27 DVTO_U8=0 KP0_U8=1 KILIM_U8=1 DKD22_U8=0 RDRIFT_U8=0 RSPKG_U8=0
