% =========================================================================
% MATLAB-LTspice Closed-Loop Reliability Framework (Dynamic Time-Stepping)
% =========================================================================
clear; clc; close all

% Start overall simulation timer
total_sim_timer = tic;

% --- 1. Initialization and Paths ---
ltspice_exe = 'C:\Users\bdrumme\AppData\Local\Programs\ADI\LTspice\LTspice.exe';
base_dir = 'C:\Users\bdrumme\OneDrive - Sandia National Laboratories\OneDrive_Projects\OE Energy Storage\Spice Model\ClosedLoop\';

asc_file = fullfile(base_dir, 'DAB_DT_MERIT_Microchip_V2_ClosedLoop.asc');
raw_file = fullfile(base_dir, 'DAB_DT_MERIT_Microchip_V2_ClosedLoop.raw');
param_file = fullfile(base_dir, 'matlab_params.txt');

max_runtime_seconds = 120;
use_thermal_loop = true; 
num_iterations = 25;  
max_timestep_ns = 1; % Set to 100ns for quick tests, 1ns for high fidelity

% --- 2. Kinetic & Dynamic Step Parameters ---
% BTI (Threshold Voltage) Parameters
A_BTI = 1.0e-7;
Ea_BTI = 0.15;
k_B = 8.617e-5;
gamma = 0.10;
n_th = 3.0;

% REDG (Body Diode) Parameters
A_BD = 5e-4;
Ea_BD = 0.25;
n_BD = 2.0;

% HCI (On-Resistance) Parameters
A_HCI = 1.0e-10;
Ea_HCI = 0.15;
beta_HCI = 1e-6;
n_Rds = 2.0;

% Target percent shifts based on baselines
Perc_shift = 1; 

Vth_baseline = 2.0;
target_delta_Vth = Perc_shift/100 * Vth_baseline;

Vf_baseline = 4.0; % Assumed standard for 3300V SiC MOSFET
target_delta_Vf = Perc_shift/100 * Vf_baseline;

Rds_baseline = 0.025; % 25 mOhm baseline for MSC025SMA330
target_delta_Rds = Perc_shift/100 * Rds_baseline;

T_case = 300; % Kelvin
R_jc_th = 2.5; % K/W
tau_ac = 10e-6; % 100 kHz switching period
T_tol = 0.1; 
T_max = 873.15; 

% Initialized to absolute zero
delta_Vth_current = 0; 
delta_Vf_current = 0; 
delta_Rds_current = 0;
T_j_converged = T_case; 
total_time_hours = 0; 

% Dynamic Storage Preallocation
vds_history = cell(num_iterations + 1, 1);
id_history = cell(num_iterations + 1, 1);
time_history = cell(num_iterations + 1, 1);
vgs_history = cell(num_iterations + 1, 1);
i_L_history = cell(num_iterations + 1, 1);

timestamp_history = zeros(num_iterations + 1, 1);
delta_Vth_history = zeros(num_iterations + 1, 1);
delta_Vf_history  = zeros(num_iterations + 1, 1);
delta_Rds_history = zeros(num_iterations + 1, 1);

E_cond_history = zeros(num_iterations + 1, 1);
ZVS_vds_history = zeros(num_iterations + 1, 1);
I_L_bias_history = zeros(num_iterations + 1, 1);

fprintf('Initializing Dynamic Electro-Thermal Extrapolation Sequence...\n\n');

% --- 3. Main Sequential Loop ---
for m = 0:num_iterations
    fprintf('=== Iteration m = %d (Cumulative Time: %.2f hrs) ===\n', m, total_time_hours);
    fprintf('Injecting Delta V_th: %.6f V | Delta V_f: %.6f V | Delta R_ds: %.6f Ohms\n', delta_Vth_current, delta_Vf_current, delta_Rds_current);
    
    timestamp_history(m+1) = total_time_hours;
    delta_Vth_history(m+1) = delta_Vth_current;
    delta_Vf_history(m+1)  = delta_Vf_current;
    delta_Rds_history(m+1) = delta_Rds_current;

    T_j_guess = T_j_converged;
    thermal_converged = false;
    thermal_iters = 0;
    
    if use_thermal_loop
        max_thermal_iters = 5;
    else
        max_thermal_iters = 1;
    end
    
    while ~thermal_converged && thermal_iters < max_thermal_iters
        thermal_iters = thermal_iters + 1;
        
        if use_thermal_loop
            fprintf('      [Thermal Loop %d/%d] Testing T_j = %.2f K...\n', thermal_iters, max_thermal_iters, T_j_guess);
        end

        % Step A: Write Configuration File
        fid = fopen(param_file, 'w');
        fprintf(fid, '.param var_delta_Vth=%.6f\n', delta_Vth_current);
        fprintf(fid, '.param var_delta_Vf=%.6f\n', -delta_Vf_current); % Polarity corrected for Vf
        fprintf(fid, '.param var_delta_Rds=%.6f\n', max(delta_Rds_current, 1e-6)); 
        fprintf(fid, '.param var_GM=1.000\n');
        fprintf(fid, '.param var_VTO=2.000\n');
        
        % Pass the time resolution parameter
        fprintf(fid, '.param var_max_step=%.3e\n', max_timestep_ns * 1e-9); 
        
        % Set the global environment temperature
        fprintf(fid, '.temp %.3f\n', T_j_guess - 273.15); 
        
        % Create an explicit parameter to force into the subcircuit
        fprintf(fid, '.param var_TEMP=%.3f\n', T_j_guess - 273.15); 
        
        fclose(fid);

        if isfile(raw_file), delete(raw_file); end

        % Step B: Asynchronous Execution 
        cmd = sprintf('"%s" -b -ascii "%s" &', ltspice_exe, asc_file);
        system(cmd);

        % Step C: Deadlock Detection
        tic; process_hung = false;
        while true
            [~, tasklist_out] = system('tasklist /FI "IMAGENAME eq LTspice.exe"');
            if ~contains(tasklist_out, 'LTspice.exe'), break; end
            if toc > max_runtime_seconds
                system('taskkill /IM LTspice.exe /F');
                process_hung = true; break;
            end
            pause(1); 
        end
        if process_hung, error('Simulation failed.'); end

        % Step D: Data Extraction
        drain_net = 'V(n002)'; 
        source_net = 'V(s1)'; 
        gate_net = 'V(g1)'; 
        current_net = 'I(V_sense)';
        inductor_net = 'I(L1)';
        
        [time, vds, id, vgs, i_L] = extract_ltspice_locus(raw_file, drain_net, source_net, gate_net, current_net, inductor_net);
        
        t_start = 990e-6; t_end = 1000e-6;   
        window_idx = time >= t_start & time <= t_end;
        
        t_win = time(window_idx); vds_win = vds(window_idx);
        id_win = id(window_idx); vgs_win = vgs(window_idx);
        i_L_win = i_L(window_idx);

        % Step E: Thermal Calculations
        instantaneous_power = vds_win .* id_win;
        E_cycle = trapz(t_win, instantaneous_power);
        T_j_new = T_case + ((E_cycle / tau_ac) * R_jc_th);
        
        if use_thermal_loop
            fprintf('         -> Calculated T_j_new = %.2f K (Delta = %.2f K)\n', T_j_new, abs(T_j_new - T_j_guess));
            if abs(T_j_new - T_j_guess) < T_tol
                fprintf('         -> Thermal convergence achieved.\n');
                thermal_converged = true;
            end
            % Force update of both variables regardless of convergence status
            T_j_guess = T_j_new;
            T_j_converged = T_j_new; 
        else
            thermal_converged = true;
            T_j_converged = T_j_new;
        end
    end
    
    % --- Step F: Performance Metrics ---
    vgs_thresh = 0.1 * max(vgs_win);
    id_thresh = 0.1 * max(id_win);
    t_vgs_10 = t_win(find(vgs_win >= vgs_thresh, 1));
    t_id_10 = t_win(find(id_win >= id_thresh, 1));
    
    if ~isempty(t_vgs_10) && ~isempty(t_id_10)
        td_on = (t_id_10 - t_vgs_10) * 1e9; 
    else
        td_on = NaN;
    end
    
    Vth_aged = 2.0 + delta_Vth_current;
    diode_indices = (id_win < -0.1) & (vgs_win < Vth_aged);
    if any(diode_indices)
        t_diode = sum(diff(t_win(diode_indices))) * 1e9; 
    else
        t_diode = 0;
    end
    
    on_indices = vgs_win >= 0.9 * max(vgs_win);
    if any(on_indices)
        E_cond = trapz(t_win(on_indices), instantaneous_power(on_indices));
    else
        E_cond = 0;
    end
    E_cond_history(m+1) = E_cond;

    idx_turn_on = find(vgs_win >= Vth_aged, 1);
    if ~isempty(idx_turn_on)
        ZVS_vds = vds_win(idx_turn_on);
    else
        ZVS_vds = NaN;
    end
    ZVS_vds_history(m+1) = ZVS_vds;

    I_L_bias = trapz(t_win, i_L_win) / tau_ac;
    I_L_bias_history(m+1) = I_L_bias;
    
    fprintf('   [+] E_cycle: %.2f uJ | E_cond: %.2f uJ | T_j: %.2f K\n', E_cycle*1e6, E_cond*1e6, T_j_converged);
    fprintf('   [+] td_on: %.2f ns | t_diode: %.2f ns | ZVS Vds: %.2f V | DC Bias: %.4f A\n', td_on, t_diode, ZVS_vds, I_L_bias);

    % Store final data
    time_history{m+1} = t_win; vds_history{m+1} = vds_win;
    id_history{m+1} = id_win; vgs_history{m+1} = vgs_win;
    i_L_history{m+1} = i_L_win;

    % --- Step G: Competitive Dynamic Time Step Calculation ---
    if m < num_iterations
        % Calculate BTI Base Damage Rate
        temperature_term_BTI = exp(-Ea_BTI / (k_B * T_j_converged));
        voltage_term_BTI = exp(gamma .* vgs_win);
        
        R_deg_base_BTI = A_BTI .* temperature_term_BTI .* voltage_term_BTI;
        delta_D_cycle_BTI = trapz(t_win, R_deg_base_BTI);
        damage_rate_BTI = delta_D_cycle_BTI / tau_ac;
        
        % Calculate REDG Damage Rate
        diode_active = id_win < -0.1;
        i_diode = abs(id_win(diode_active));
        t_diode_win = t_win(diode_active);
        
        if length(t_diode_win) > 1
            temp_term_BD = exp(-Ea_BD / (k_B * T_j_converged));
            R_deg_BD = A_BD .* (i_diode.^n_BD) .* temp_term_BD;
            delta_P_cycle_BD = trapz(t_diode_win, R_deg_BD);
        else
            delta_P_cycle_BD = 0;
        end
        damage_rate_BD = delta_P_cycle_BD / tau_ac;

        % Calculate HCI Damage Rate (using equivalent series resistance shift)
        temperature_term_HCI = exp(-Ea_HCI / (k_B * T_j_converged));
        voltage_current_term_HCI = exp(beta_HCI .* abs(vds_win)) .* abs(id_win);
        R_deg_base_HCI = A_HCI .* temperature_term_HCI .* voltage_current_term_HCI;
        delta_D_cycle_HCI = trapz(t_win, R_deg_base_HCI);
        damage_rate_HCI = delta_D_cycle_HCI / tau_ac;

        % Calculate required time for Vth shift using Damage State formulation
        if damage_rate_BTI > 0
            D_current_BTI = (delta_Vth_current)^n_th;
            D_target_BTI = (delta_Vth_current + target_delta_Vth)^n_th;
            dt_seconds_Vth = (D_target_BTI - D_current_BTI) / damage_rate_BTI;
        else
            dt_seconds_Vth = inf;
        end
        
        % Calculate required time for Vf shift
        if damage_rate_BD > 0
            dt_seconds_Vf = target_delta_Vf / damage_rate_BD;
        else
            dt_seconds_Vf = inf;
        end

        % Calculate required time for Rds shift
        if damage_rate_HCI > 0
            D_current_HCI = (delta_Rds_current)^n_Rds;
            D_target_HCI = (delta_Rds_current + target_delta_Rds)^n_Rds;
            dt_seconds_Rds = (D_target_HCI - D_current_HCI) / damage_rate_HCI;
        else
            dt_seconds_Rds = inf;
        end
        
        % Select the minimum time step
        dt_seconds = min([dt_seconds_Vth, dt_seconds_Vf, dt_seconds_Rds]);
        dt_hours = dt_seconds / 3600;
        
        if dt_seconds == dt_seconds_Vth
            limiting_mechanism = 'V_th (BTI)';
        elseif dt_seconds == dt_seconds_Vf
            limiting_mechanism = 'V_f (REDG)';
        else
            limiting_mechanism = 'R_ds (HCI)';
        end
        
        % Calculate proportional parameter shifts based on actual time stepped
        actual_D_added_BTI = damage_rate_BTI * dt_seconds;
        new_Vth = (D_current_BTI + actual_D_added_BTI)^(1/n_th);
        actual_delta_Vth = new_Vth - delta_Vth_current;
        
        actual_delta_Vf = damage_rate_BD * dt_seconds;

        actual_D_added_HCI = damage_rate_HCI * dt_seconds;
        new_Rds = (D_current_HCI + actual_D_added_HCI)^(1/n_Rds);
        actual_delta_Rds = new_Rds - delta_Rds_current;
        
        % Update States
        delta_Vth_current = delta_Vth_current + actual_delta_Vth;
        delta_Vf_current = delta_Vf_current + actual_delta_Vf;
        delta_Rds_current = delta_Rds_current + actual_delta_Rds;
        total_time_hours = total_time_hours + dt_hours;
        
        fprintf('   -> Limiting Mechanism: %s dictated a %.2f hr step.\n', limiting_mechanism, dt_hours);
        fprintf('   -> Extrapolated Delta V_th: %.6f V\n', delta_Vth_current);
        fprintf('   -> Extrapolated Delta V_f: %.6f V\n', delta_Vf_current);
        fprintf('   -> Extrapolated Delta R_ds: %.6f Ohms\n\n', delta_Rds_current);
    end
end

% --- 4. Plotting Results (POSTER EXPORT) ---
% Setup colormap and legend labels for dynamic iteration count
cmap = turbo(num_iterations + 1);
x_labels = cell(num_iterations + 1, 1);
for k = 1:(num_iterations + 1)
    x_labels{k} = sprintf('m=%d', k-1);
end

% Locate zero crossing for alignment
t_zero_idx = find(vgs_history{1} > 0.5 * max(vgs_history{1}), 1);
if isempty(t_zero_idx), t_zero_idx = 1; end
t_zero = time_history{1}(t_zero_idx);

% POSTER FIGURE 1: Commutation Edge
figure(101);
set(gcf, 'Position', [100, 100, 1000, 600], 'Color', 'w'); 
hold on; grid on; box on;
for k = 1:(num_iterations + 1)
    plot((time_history{k} - t_zero)*1e9, vds_history{k}, '-', 'Color', cmap(k,:), 'LineWidth', 2.5, ...
        'DisplayName', sprintf('m=%d (%.0f hrs)', k-1, timestamp_history(k)));
end
ylabel('Drain-Source Voltage (V)', 'FontWeight', 'bold'); 
xlabel('Time relative to turn-on (ns)', 'FontWeight', 'bold');
title('Commutation Edge (Drain-Source Voltage)', 'FontWeight', 'bold', 'FontSize', 20);
xlim([-50, 250]); 
set(gca, 'FontSize', 18, 'LineWidth', 1.5, 'FontName', 'Arial');
legend('show', 'Location', 'eastoutside', 'FontSize', 14);

% POSTER FIGURE 2: Transformer Primary DC Bias Drift
figure(102);
set(gcf, 'Position', [150, 150, 1000, 600], 'Color', 'w'); 
b0 = bar(1:(num_iterations + 1), I_L_bias_history * 1000); 
b0.FaceColor = 'flat'; 
for k = 1:(num_iterations + 1)
    b0.CData(k,:) = cmap(k,:);
end
grid on; box on;
set(gca, 'XTick', 1:(num_iterations + 1), 'XTickLabel', x_labels, 'FontSize', 18, 'LineWidth', 1.5, 'FontName', 'Arial');
ylabel('DC Bias Current (mA)', 'FontWeight', 'bold');
title('Transformer Primary DC Bias Drift', 'FontWeight', 'bold', 'FontSize', 20);

% POSTER FIGURE 3: Conduction Loss Expansion
figure(103);
set(gcf, 'Position', [200, 200, 1000, 600], 'Color', 'w'); 
b2 = bar(1:(num_iterations + 1), E_cond_history * 1e6);
b2.FaceColor = 'flat'; 
for k = 1:(num_iterations + 1)
    b2.CData(k,:) = cmap(k,:);
end
grid on; box on;
set(gca, 'XTick', 1:(num_iterations + 1), 'XTickLabel', x_labels, 'FontSize', 18, 'LineWidth', 1.5, 'FontName', 'Arial');
ylabel('Conduction Energy (\muJ)', 'FontWeight', 'bold');
title('Conduction Loss Expansion', 'FontWeight', 'bold', 'FontSize', 20);

% POSTER FIGURE 4: Parameter Degradation Over Time
figure(104);
set(gcf, 'Position', [250, 250, 600, 900], 'Color', 'w'); 

% Offset zero-time timestamp slightly to allow logarithmic rendering
log_time_plot = timestamp_history;
log_time_plot(log_time_plot == 0) = 1e-3; 

subplot(3,1,1);
semilogx(log_time_plot, delta_Vth_history, '-o', 'LineWidth', 2.5, 'MarkerSize', 8, 'Color', [0 0.4470 0.7410]);
grid on; box on;
ylabel('\Delta V_{th} (V)', 'FontWeight', 'bold');
title('Threshold Voltage Shift vs. Time', 'FontWeight', 'bold', 'FontSize', 20);
set(gca, 'FontSize', 16, 'LineWidth', 1.5, 'FontName', 'Arial');

subplot(3,1,2);
semilogx(log_time_plot, delta_Vf_history, '-o', 'LineWidth', 2.5, 'MarkerSize', 8, 'Color', [0.8500 0.3250 0.0980]);
grid on; box on;
ylabel('\Delta V_f (V)', 'FontWeight', 'bold');
title('Forward Voltage Drop Shift vs. Time', 'FontWeight', 'bold', 'FontSize', 20);
set(gca, 'FontSize', 16, 'LineWidth', 1.5, 'FontName', 'Arial');

subplot(3,1,3);
semilogx(log_time_plot, delta_Rds_history * 1000, '-o', 'LineWidth', 2.5, 'MarkerSize', 8, 'Color', [0.9290 0.6940 0.1250]);
grid on; box on;
xlabel('Cumulative Time (hrs)', 'FontWeight', 'bold');
ylabel('\Delta R_{ds} (m\Omega)', 'FontWeight', 'bold');
title('On-Resistance Shift vs. Time', 'FontWeight', 'bold', 'FontSize', 20);
set(gca, 'FontSize', 16, 'LineWidth', 1.5, 'FontName', 'Arial');

% --- 5. Save Workspace ---
elapsed_sim_time = toc(total_sim_timer);
current_datetime = char(datetime('now', 'Format', 'yyMMdd_HHmm'));
save_filename = sprintf('Simulation_Workspace_%s_Duration_%.1fs.mat', current_datetime, elapsed_sim_time);
save_filepath = fullfile(base_dir, save_filename);
save(save_filepath);
fprintf('Simulation complete. Workspace saved to: %s\n', save_filepath);

% =========================================================================
% PARSING FUNCTION 
% =========================================================================
function [time_array, vds_array, id_array, vgs_array, i_L_array] = extract_ltspice_locus(raw_filepath, drain_node, source_node, gate_node, current_node, inductor_node)
    file_info = dir(raw_filepath);
    if isempty(file_info) || file_info.bytes == 0, error('Invalid .raw file.'); end
    fid = fopen(raw_filepath, 'r');
    num_vars = 0;
    while ~feof(fid)
        line = fgetl(fid);
        if ~ischar(line), break; end
        if startsWith(line, 'No. Variables:'), num_vars = sscanf(line, 'No. Variables: %d');
        elseif startsWith(line, 'Variables:'), break; end
    end
    var_map = dictionary();
    for i = 1:num_vars
        line = strtrim(fgetl(fid));
        tokens = strsplit(line); 
        % Force the dictionary key to lowercase for robust mapping
        if length(tokens) >= 2, var_map(lower(tokens{2})) = str2double(tokens{1}) + 2; end
    end
    while ~feof(fid)
        line = fgetl(fid);
        if ischar(line) && startsWith(line, 'Values:'), break; end
    end
    raw_data = fscanf(fid, '%f'); fclose(fid);
    actual_points = floor(length(raw_data) / (num_vars + 1));
    raw_data = raw_data(1:(actual_points * (num_vars + 1))); 
    data_matrix = reshape(raw_data, num_vars + 1, actual_points)';
    
    % Force all lookup strings to lowercase to match the dictionary
    time_array = data_matrix(:, var_map('time')); 
    v_drain = data_matrix(:, var_map(lower(drain_node)));
    v_source = data_matrix(:, var_map(lower(source_node)));
    v_gate = data_matrix(:, var_map(lower(gate_node)));
    id_array = data_matrix(:, var_map(lower(current_node)));
    i_L_array = data_matrix(:, var_map(lower(inductor_node)));
    
    vds_array = v_drain - v_source;
    vgs_array = v_gate - v_source;
end