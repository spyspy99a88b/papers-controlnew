% Permuted-label initialization for the assignment-free fencing simulation.
%
% This script keeps the physical scenario from ini_paper.m but changes the
% channel labels consistently. New channel i receives the old channel
% PERM_OLD_FROM_NEW(i), and the communication graph, pinning, nominal offsets,
% observer estimates, and desired-position initial conditions are permuted by
% the same map.
clc;
run('ini_paper.m');

%% Label permutation
% New labels 1..6 correspond to old physical labels PERM_OLD_FROM_NEW.
% The default permutes the four surviving vehicles and swaps the two dropout
% vehicles. This tests whether the enclosing response is tied to the active
% USV identities, while preserving the same active-label set after dropout.
if exist('PERMUTATION_TEST_MAP', 'var') && ~isempty(PERMUTATION_TEST_MAP)
    PERM_OLD_FROM_NEW = PERMUTATION_TEST_MAP(:).';
else
    PERM_OLD_FROM_NEW = [3 1 4 2 6 5];
end
if ~isequal(sort(PERM_OLD_FROM_NEW), 1:6)
    error('PERM_OLD_FROM_NEW must be a permutation of 1:6.');
end
PERM_NEW_FROM_OLD = zeros(1, 6);
PERM_NEW_FROM_OLD(PERM_OLD_FROM_NEW) = 1:6;

%% Permute topology, pinning, and nominal offsets
A_raw1 = A_raw1(PERM_OLD_FROM_NEW, PERM_OLD_FROM_NEW);
A_raw2 = A_raw2(PERM_OLD_FROM_NEW, PERM_OLD_FROM_NEW);
beta1 = beta1(PERM_OLD_FROM_NEW);
beta2 = beta2(PERM_OLD_FROM_NEW);
p_off_set1 = p_off_set1(:, PERM_OLD_FROM_NEW);
p_off_set2 = p_off_set2(:, PERM_OLD_FROM_NEW);

%% Permute channel-wise observer and desired-position initial conditions
p_hat_p_old = cell(1, 6);
p_hat_v_old = cell(1, 6);
p_d_old = cell(1, 6);
for k = 1:6
    p_hat_p_old{k} = eval(sprintf('p_hat_p%d0', k));
    p_hat_v_old{k} = eval(sprintf('p_hat_v%d0', k));
    p_d_old{k} = eval(sprintf('p_d_%d0', k));
end

for newId = 1:6
    oldId = PERM_OLD_FROM_NEW(newId);
    eval(sprintf('p_hat_p%d0 = p_hat_p_old{%d};', newId, oldId));
    eval(sprintf('p_hat_v%d0 = p_hat_v_old{%d};', newId, oldId));
    eval(sprintf('p_d_%d0 = p_d_old{%d};', newId, oldId));
end

active_after_new = (sum(abs(A_raw2), 1).' + sum(abs(A_raw2), 2) + abs(beta2(:))) > 0;
dropped_new = find(~active_after_new).';
dropped_old = PERM_OLD_FROM_NEW(dropped_new);

fprintf('Permuted-label initialization loaded.\n');
fprintf('  old-from-new map: [%s]\n', num2str(PERM_OLD_FROM_NEW));
fprintf('  post-switch active new labels: [%s]\n', num2str(find(active_after_new).'));
fprintf('  post-switch dropped new labels: [%s], corresponding old labels: [%s]\n', ...
    num2str(dropped_new), num2str(dropped_old));
