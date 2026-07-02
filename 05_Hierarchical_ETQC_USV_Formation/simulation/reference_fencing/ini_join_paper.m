% Join-case initialization for the fencing simulation.
% Scenario: four active USVs before t = 50 s; USV_new joins at t = 50 s.
% Internally, USV_new is stored in channel 5 for model compatibility.
% USV6 is kept inactive for compatibility with the six-agent Simulink model.
clc;

%% 1. Target initial state
p00 = [-7; -2];
v00 = [0.1; 0.1];

%% 2. Communication topology and target pinning
% Pre-switch active set: {1,2,3,4}.
A_raw1 = [0 1 0 1 0 0;
          1 0 1 1 0 0;
          0 1 0 1 0 0;
          1 1 1 0 0 0;
          0 0 0 0 0 0;
          0 0 0 0 0 0];

% Post-switch active set: {1,2,3,4,new}. USV_new joins from the outer
% lower-right side through USV1 and USV2, keeping the reconfiguration local
% while preserving active-edge separation from its nearest neighbors.
A_raw2 = [0 1 0 1 1 0;
          1 0 1 1 1 0;
          0 1 0 1 0 0;
          1 1 1 0 0 0;
          1 1 0 0 0 0;
          0 0 0 0 0 0];

beta1 = [0; 1; 1; 0; 0; 0];
beta2 = [0; 1; 1; 0; 0; 0];

%% 3. Nominal offset data retained for model compatibility
R = 10;
p_off_set1 = [R*cos(0) R*cos(pi/2) R*cos(pi) R*cos(3*pi/2) R*cos(4*pi/3) R*cos(5*pi/3);
              R*sin(0) R*sin(pi/2) R*sin(pi) R*sin(3*pi/2) R*sin(4*pi/3) R*sin(5*pi/3)];
p_off_set2 = [R*cos(0) R*cos(2*pi/5) R*cos(4*pi/5) R*cos(6*pi/5) R*cos(8*pi/5) R*cos(5*pi/3);
              R*sin(0) R*sin(2*pi/5) R*sin(4*pi/5) R*sin(6*pi/5) R*sin(8*pi/5) R*sin(5*pi/3)];

%% 4. Observer and desired-position initial conditions
% The first four USVs start near a four-vehicle enclosing pattern. This keeps
% the join case focused on active-set expansion rather than a large initial
% formation transient.
p_hat_p10 = p00 + [ 3; -2];
p_hat_v10 = v00 + [ 0.02; -0.01];
p_d_10    = [-2; -16];

p_hat_p20 = p00 + [-2;  3];
p_hat_v20 = v00 + [-0.01;  0.02];
p_d_20    = [7; 3];

p_hat_p30 = p00 + [ 4;  1];
p_hat_v30 = v00 + [ 0.015; 0.015];
p_d_30    = [-12; 12];

p_hat_p40 = p00 + [-3; -2];
p_hat_v40 = v00 + [-0.02; -0.015];
p_d_40    = [-21; -7];

% USV_new waits at an outer lower-right staging offset before joining. The
% join-specific model keeps this offset moving with the target until t = 50 s.
p_hat_p50 = p00 + [ 2; -2];
p_hat_v50 = v00 + [ 0.01; 0.02];
p_d_50    = p00 + [20; -18];

% USV6 remains inactive throughout this scenario.
p_hat_p60 = [85; 20];
p_hat_v60 = [ 0;  0];
p_d_60    = [85; 20];

USE_RESTART    = 1;
USE_SELF_ORDER = 1;
USE_PPC        = 1;
USE_SAT        = 1;

disp('Join-case initialization loaded: active set {1,2,3,4} -> {1,2,3,4,5} at t = 50 s.');
