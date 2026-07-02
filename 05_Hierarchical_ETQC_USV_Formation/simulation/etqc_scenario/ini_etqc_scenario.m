function cfg = ini_etqc_scenario()
%INI_ETQC_SCENARIO Scenario configuration for the ETQC USV formation paper.
% Use cfg = ini_etqc_scenario() from scripts, or call without output to place
% cfg in the MATLAB base workspace for Simulink experiments.

cfg = struct();
cfg.name = 'etqc_usv_formation_main';
cfg.description = 'Four-follower USV formation under quantized, delayed, lossy event-triggered communication.';

%% Simulation grid
cfg.sim.T = 300;
cfg.sim.dt = 0.01;
cfg.sim.eventPeriod = 0.05;
cfg.sim.seed = 20260702;

%% Agents and leader
cfg.N = 4;
cfg.leader.type = 's_curve';
cfg.leader.state = @(t) localLeaderState(t);
cfg.leader.circularState = @(t) localCircularLeaderState(t);

% Columns are follower offsets [dx; dy; dpsi] relative to the leader.
cfg.formation.offsets = [ ...
     0, -8, -8, -16; ...
     0,  4, -4,   0; ...
     0,  0,  0,   0];

% A(i,j)=1 means follower i receives from follower j.
cfg.graph.A = zeros(cfg.N);
cfg.graph.A(2,1) = 1;
cfg.graph.A(3,1) = 1;
cfg.graph.A(4,2) = 1;
cfg.graph.A(4,3) = 1;

% b(i)=1 means follower i receives the virtual leader.
cfg.graph.b = [1; 0; 0; 0];
cfg.graph.edges = {'0->1', '1->2', '1->3', '2->4', '3->4'};

%% Network and quantization
cfg.network.main.lossProbability = 0.15;
cfg.network.main.maxDelay = 0.5;
cfg.network.main.maxConsecutiveLosses = 3;
cfg.network.robust.lossProbability = 0.30;
cfg.network.robust.maxDelay = 1.0;
cfg.network.robust.maxConsecutiveLosses = 5;
cfg.network.sensitivity.lossProbability = [0, 0.05, 0.15, 0.30];
cfg.network.sensitivity.maxDelay = [0.1, 0.5, 1.0];

cfg.quantizer.type = 'uniform';
cfg.quantizer.positionStep = 0.05;
cfg.quantizer.positionStepCandidates = [0.05, 0.10];
cfg.quantizer.headingStep = deg2rad(0.5);
cfg.quantizer.headingStepCandidates = deg2rad([0.5, 1.0]);
cfg.quantizer.velocityStep = 0.02;

%% Event-triggered settings
cfg.trigger.communication.sigmaCandidates = [0.01, 0.05, 0.10, 0.20];
cfg.trigger.communication.sigma = 0.05;
cfg.trigger.communication.epsilon = 1e-3;
cfg.trigger.control.rho = 0.05;
cfg.trigger.control.epsilon = 1e-3;

%% USV parameters aligned with the current reference handoff
cfg.usv.m11 = 24.9;
cfg.usv.m22 = 33.8;
cfg.usv.m33 = 2.86;
cfg.usv.Du = 12;
cfg.usv.Dv = 17;
cfg.usv.Dr = 0.5;
cfg.usv.tauLimitSurge = 800;
cfg.usv.tauLimitYaw = 400;

cfg.disturbance.profile = @(t, i) localDisturbance(t, i);
cfg.disturbance.description = 'Bounded channel-wise sinusoidal disturbance with agent-dependent phase.';

%% Planned comparison methods and metrics
cfg.methods = struct( ...
    'M1', 'Proposed quantized hierarchical ETM with delay/loss cache and ESO/DOB', ...
    'M2', 'Periodic communication with the same robust controller', ...
    'M3', 'ETM without delay/dropout compensation', ...
    'M4', 'Quantized ETM without ESO/DOB', ...
    'M5', 'Existing quantized USV formation baseline');

cfg.metrics = {'E_RMS', 'E_max', 'E_ss', 'CSR', 'AIT', 'J_tau'};
cfg.figures = { ...
    'system_architecture', ...
    'formation_trajectories', ...
    'formation_errors', ...
    'control_inputs', ...
    'event_raster', ...
    'communication_count', ...
    'loss_delay_traces', ...
    'disturbance_estimation', ...
    'robustness_heatmap'};

if nargout == 0
    assignin('base', 'cfg', cfg);
    fprintf('Loaded ETQC USV scenario into base workspace as cfg.\n');
end
end

function s = localLeaderState(t)
x = 0.2 .* t;
y = 10 .* sin(0.02 .* t);
dx = 0.2 + zeros(size(t));
dy = 0.2 .* cos(0.02 .* t);
psi = atan2(dy, dx);
s = struct('x', x, 'y', y, 'dx', dx, 'dy', dy, 'psi', psi);
end

function s = localCircularLeaderState(t)
x = 30 .* sin(0.02 .* t);
y = 30 .* cos(0.02 .* t);
dx = 0.6 .* cos(0.02 .* t);
dy = -0.6 .* sin(0.02 .* t);
psi = atan2(dy, dx);
s = struct('x', x, 'y', y, 'dx', dx, 'dy', dy, 'psi', psi);
end

function d = localDisturbance(t, i)
d = [ ...
    1.5 .* sin(0.05 .* t + i) + 0.5 .* sin(0.2 .* t) + 0.3; ...
    1.2 .* cos(0.04 .* t + i) + 0.4 .* sin(0.15 .* t); ...
    0.5 .* sin(0.08 .* t + i) + 0.2 .* cos(0.3 .* t)];
end
