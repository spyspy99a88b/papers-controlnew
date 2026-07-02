function summaryTbl = compare_permutation_consistency(baseCase, permCase)
%COMPARE_PERMUTATION_CONSISTENCY Compare M1 with a consistently relabeled run.
%
% The test supports the phrase "permutation-consistent assignment-free
% reconfiguration" at the ensemble level. Because assignment-free guidance does
% not bind a physical USV to a fixed geometric slot, the primary comparison is
% set-wise: enclosing geometry, safety margin, and PPC feasibility under a
% consistently relabeled active fleet.

    if nargin < 1 || isempty(baseCase)
        baseCase = 'abl_M1_proposed';
    end
    if nargin < 2 || isempty(permCase)
        permCase = 'abl_M1_permuted';
    end

    outDir = fullfile('figures_OE', 'Permutation_Consistency');
    if ~exist(outDir, 'dir'), mkdir(outDir); end
    if ~exist('sim_results', 'dir'), mkdir('sim_results'); end

    set(groot, 'defaultFigureVisible', 'off');
    set_plot_defaults();

    base = load_case(baseCase);
    perm = load_case(permCase);
    permMap = perm.permOldFromNew;
    newFromOld = zeros(1, 6);
    newFromOld(permMap) = 1:6;

    cmp = compute_relabel_metrics(base, perm, newFromOld);
    summaryTbl = build_summary_table(base, perm, cmp, permMap, newFromOld);
    writetable(summaryTbl, fullfile('sim_results', 'permutation_consistency_summary.csv'));
    save(fullfile('sim_results', 'permutation_consistency_summary.mat'), ...
        'summaryTbl', 'cmp', 'baseCase', 'permCase', 'permMap', 'newFromOld');

    plot_permutation_figure(base, perm, cmp, permMap, newFromOld, outDir);

    fprintf('Permutation-consistency comparison generated in %s\n', outDir);
    disp(summaryTbl);
end

%% ========================= metrics =========================
function cmp = compute_relabel_metrics(base, perm, newFromOld)
    n = size(base.pAgent, 1);
    posErr = nan(n, 6);
    rhoErr = nan(n, 6);
    boundErr = nan(n, 6);

    for oldId = 1:6
        newId = newFromOld(oldId);
        valid = base.validMask(:, oldId) & perm.validMask(:, newId);
        diffPos = vecnorm(base.pAgent(:,:,oldId) - perm.pAgent(:,:,newId), 2, 2);
        diffRho = abs(base.rho(:,oldId) - perm.rho(:,newId));
        diffBound = max(abs(base.bounds(:,:,oldId) - perm.bounds(:,:,newId)), [], 2);
        posErr(valid, oldId) = diffPos(valid);
        rhoErr(valid, oldId) = diffRho(valid);
        boundErr(valid, oldId) = diffBound(valid);
    end

    targetErr = vecnorm(base.p0 - perm.p0, 2, 2);
    cmp.maxPosErrByTime = max(posErr, [], 2, 'omitnan');
    cmp.maxRhoErrByTime = max(rhoErr, [], 2, 'omitnan');
    cmp.maxBoundErrByTime = max(boundErr, [], 2, 'omitnan');
    cmp.maxRelabelledTrajectoryError = max(posErr, [], 'all', 'omitnan');
    cmp.maxRelabelledRangeError = max(rhoErr, [], 'all', 'omitnan');
    cmp.maxRelabelledBoundError = max(boundErr, [], 'all', 'omitnan');
    cmp.maxTargetError = max(targetErr, [], 'omitnan');
    [cmp.setHausdorffByTime, cmp.centerErrByTime, cmp.radiusProfileErrByTime] = ...
        compute_set_geometry_errors(base, perm);
    cmp.maxSetHausdorffError = max(cmp.setHausdorffByTime, [], 'omitnan');
    cmp.meanSetHausdorffError = mean(cmp.setHausdorffByTime, 'omitnan');
    cmp.maxCenterError = max(cmp.centerErrByTime, [], 'omitnan');
    cmp.maxRadiusProfileError = max(cmp.radiusProfileErrByTime, [], 'omitnan');
    cmp.minDistanceBase = min(base.minPairActive, [], 'omitnan');
    cmp.minDistancePerm = min(perm.minPairActive, [], 'omitnan');
    cmp.maxMinDistanceDiff = max(abs(base.minPairActive - perm.minPairActive), [], 'omitnan');
    cmp.maxPPCBase = compute_ppc_violation(base);
    cmp.maxPPCPerm = compute_ppc_violation(perm);
    cmp.activeAfterBase = find(base.activeAfter);
    cmp.activeAfterPerm = find(perm.activeAfter);
    cmp.droppedBase = find(~base.activeAfter);
    cmp.droppedPerm = find(~perm.activeAfter);
end

function [setHausdorff, centerErr, radiusProfileErr] = compute_set_geometry_errors(base, perm)
    n = size(base.pAgent, 1);
    setHausdorff = nan(n, 1);
    centerErr = nan(n, 1);
    radiusProfileErr = nan(n, 1);

    for k = 1:n
        idxBase = find(base.validMask(k,:));
        idxPerm = find(perm.validMask(k,:));
        if isempty(idxBase) || numel(idxBase) ~= numel(idxPerm)
            continue;
        end
        PB = squeeze(base.pAgent(k,:,idxBase)).';
        PP = squeeze(perm.pAgent(k,:,idxPerm)).';
        D = pairwise_distance(PB, PP);
        setHausdorff(k) = max(max(min(D, [], 2)), max(min(D, [], 1)));
        centerErr(k) = norm(mean(PB, 1) - mean(PP, 1));

        rBase = sort(vecnorm(PB - base.p0(k,:), 2, 2));
        rPerm = sort(vecnorm(PP - perm.p0(k,:), 2, 2));
        radiusProfileErr(k) = max(abs(rBase - rPerm));
    end
end

function D = pairwise_distance(A, B)
    D = nan(size(A,1), size(B,1));
    for i = 1:size(A,1)
        for j = 1:size(B,1)
            D(i,j) = norm(A(i,:) - B(j,:));
        end
    end
end

function v = compute_ppc_violation(d)
    v = 0;
    for i = 1:6
        valid = d.validMask(:, i);
        if ~any(valid), continue; end
        rho = d.rho(valid, i);
        lower = d.bounds(valid, 1, i);
        upper = d.bounds(valid, 2, i);
        v = max(v, max([rho - upper; lower - rho; 0], [], 'omitnan'));
    end
end

function summaryTbl = build_summary_table(base, perm, cmp, permMap, ~)
    permutationOldFromNew = string(sprintf('[%s]', strtrim(num2str(permMap))));
    baseActiveAfterLabels = string(label_list(cmp.activeAfterBase));
    permutedActiveAfterLabels = string(label_list(cmp.activeAfterPerm));
    baseDroppedLabels = string(label_list(cmp.droppedBase));
    permutedDroppedLabels = string(label_list(cmp.droppedPerm));
    physicalActiveAfterFromPerm = string(label_list(sort(permMap(cmp.activeAfterPerm))));
    physicalDroppedFromPerm = string(label_list(sort(permMap(cmp.droppedPerm))));

    maxRelabelledTrajectoryError_m = cmp.maxRelabelledTrajectoryError;
    maxRelabelledRangeError_m = cmp.maxRelabelledRangeError;
    maxRelabelledBoundError_m = cmp.maxRelabelledBoundError;
    maxSetHausdorffError_m = cmp.maxSetHausdorffError;
    meanSetHausdorffError_m = cmp.meanSetHausdorffError;
    maxCenterError_m = cmp.maxCenterError;
    maxRadiusProfileError_m = cmp.maxRadiusProfileError;
    maxTargetError_m = cmp.maxTargetError;
    minDistanceBase_m = cmp.minDistanceBase;
    minDistancePermuted_m = cmp.minDistancePerm;
    maxMinDistanceDiff_m = cmp.maxMinDistanceDiff;
    maxPPCViolationBase_m = cmp.maxPPCBase;
    maxPPCViolationPermuted_m = cmp.maxPPCPerm;
    switchTime_s = base.switchTime;
    permutedSwitchTime_s = perm.switchTime;

    summaryTbl = table(permutationOldFromNew, ...
        baseActiveAfterLabels, permutedActiveAfterLabels, ...
        baseDroppedLabels, permutedDroppedLabels, ...
        physicalActiveAfterFromPerm, physicalDroppedFromPerm, ...
        switchTime_s, permutedSwitchTime_s, ...
        maxRelabelledTrajectoryError_m, maxRelabelledRangeError_m, ...
        maxRelabelledBoundError_m, maxSetHausdorffError_m, ...
        meanSetHausdorffError_m, maxCenterError_m, ...
        maxRadiusProfileError_m, maxTargetError_m, ...
        minDistanceBase_m, minDistancePermuted_m, maxMinDistanceDiff_m, ...
        maxPPCViolationBase_m, maxPPCViolationPermuted_m);
end

function txt = label_list(ids)
    if isempty(ids)
        txt = '{}';
    else
        txt = sprintf('{%s}', strtrim(num2str(ids(:).')));
    end
end

%% ========================= figure =========================
function plot_permutation_figure(base, perm, cmp, permMap, newFromOld, outDir)
    C = colors();
    fig = figure('Name', 'Permutation consistency', ...
        'Units', 'centimeters', 'Position', [1.5, 1.5, 18.2, 18.0], ...
        'Color', 'w');
    tl = tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

    ax1 = nexttile(tl, 1); hold(ax1, 'on'); box(ax1, 'on'); grid(ax1, 'on');
    style_axes(ax1);
    plot(ax1, base.p0(:,1), base.p0(:,2), 'k--', 'LineWidth', 1.4, ...
        'DisplayName', 'Target');
    hBase = gobjects(6, 1);
    hPerm = gobjects(6, 1);
    for oldId = 1:6
        newId = newFromOld(oldId);
        validBase = base.validMask(:, oldId);
        validPerm = perm.validMask(:, newId);
        hBase(oldId) = plot(ax1, base.pAgent(validBase,1,oldId), ...
            base.pAgent(validBase,2,oldId), '-', ...
            'Color', C.agent(oldId,:), 'LineWidth', 1.15, ...
            'DisplayName', sprintf('Base old %d', oldId));
        hPerm(oldId) = plot(ax1, perm.pAgent(validPerm,1,newId), ...
            perm.pAgent(validPerm,2,newId), ':', ...
            'Color', [0.05 0.05 0.05], 'LineWidth', 0.85, ...
            'HandleVisibility', 'off');
    end
    axis(ax1, 'equal');
    xlim(ax1, [-30 170]);
    ylim(ax1, [-35 90]);
    xlabel(ax1, '$x$ (m)');
    ylabel(ax1, '$y$ (m)');
    text(ax1, 0.02, 0.96, '(a)', 'Units', 'normalized', ...
        'FontWeight', 'bold', 'FontSize', 10, 'Interpreter', 'none');
    legend(ax1, [hBase(1), hPerm(1)], ...
        {'Original labels', 'Relabelled permuted run'}, ...
        'Location', 'southoutside', 'Box', 'off', 'FontSize', 7.5);

    ax2 = nexttile(tl, 2); hold(ax2, 'on'); box(ax2, 'on'); grid(ax2, 'on');
    style_axes(ax2);
    ySet = cmp.setHausdorffByTime;
    yCenter = cmp.centerErrByTime;
    plot(ax2, base.t, ySet, '-', 'Color', C.blue, 'LineWidth', 1.45, ...
        'DisplayName', 'Set Hausdorff error');
    plot(ax2, base.t, yCenter, '--', 'Color', C.red, 'LineWidth', 1.20, ...
        'DisplayName', 'Center error');
    xline(ax2, base.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
    xlabel(ax2, 'Time (s)');
    ylabel(ax2, 'Set-level geometry error (m)');
    xlim(ax2, [0 80]);
    top = max([ySet; yCenter], [], 'omitnan');
    ylim(ax2, [0, max(1, 1.12*top)]);
    text(ax2, 0.02, 0.94, '(b)', 'Units', 'normalized', ...
        'FontWeight', 'bold', 'FontSize', 10, 'Interpreter', 'none');
    text(ax2, 0.98, 0.13, sprintf('max set error = %.2f m', cmp.maxSetHausdorffError), ...
        'Units', 'normalized', 'HorizontalAlignment', 'right', ...
        'FontSize', 8.0, 'Color', C.blue);
    legend(ax2, 'Location', 'northeast', 'Box', 'off', 'FontSize', 7.2);

    ax3 = nexttile(tl, 3); hold(ax3, 'on'); box(ax3, 'on'); grid(ax3, 'on');
    style_axes(ax3);
    plot(ax3, base.t, base.minPairActive, '-', 'Color', C.blue, ...
        'LineWidth', 1.35, 'DisplayName', 'Original labels');
    plot(ax3, perm.t, perm.minPairActive, '--', 'Color', C.red, ...
        'LineWidth', 1.25, 'DisplayName', 'Permuted labels');
    yline(ax3, 10, 'r:', 'LineWidth', 1.0, 'HandleVisibility', 'off');
    xline(ax3, base.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
    xlabel(ax3, 'Time (s)');
    ylabel(ax3, 'Minimum active distance (m)');
    xlim(ax3, [0 80]);
    ylim(ax3, [8 62]);
    text(ax3, 0.02, 0.94, '(c)', 'Units', 'normalized', ...
        'FontWeight', 'bold', 'FontSize', 10, 'Interpreter', 'none');
    legend(ax3, 'Location', 'northeast', 'Box', 'off', 'FontSize', 7.5);

    ax4 = nexttile(tl, 4); hold(ax4, 'on'); axis(ax4, 'off');
    text(ax4, 0.02, 0.94, '(d)', 'Units', 'normalized', ...
        'FontWeight', 'bold', 'FontSize', 10, 'Interpreter', 'none');
    info = sprintf(['Permutation old-from-new: [%s]\n\n', ...
        'Original active after switch: %s\n', ...
        'Permuted active after switch: %s\n\n', ...
        'Original dropped labels: %s\n', ...
        'Permuted dropped labels: %s\n', ...
        'Same physical dropped set after inverse relabeling: %s\n\n', ...
        'Max set Hausdorff error: %.2f m\n', ...
        'Max center error: %.2f m\n', ...
        'Max radial-profile error: %.2f m\n\n', ...
        'Min distance: %.3f m / %.3f m\n', ...
        'Max PPC violation: %.3g m / %.3g m'], ...
        strtrim(num2str(permMap)), ...
        label_list(cmp.activeAfterBase), ...
        label_list(cmp.activeAfterPerm), ...
        label_list(cmp.droppedBase), ...
        label_list(cmp.droppedPerm), ...
        label_list(sort(permMap(cmp.droppedPerm))), ...
        cmp.maxSetHausdorffError, ...
        cmp.maxCenterError, ...
        cmp.maxRadiusProfileError, ...
        cmp.minDistanceBase, cmp.minDistancePerm, ...
        cmp.maxPPCBase, cmp.maxPPCPerm);
    text(ax4, 0.04, 0.82, info, 'Units', 'normalized', ...
        'FontName', 'Times New Roman', 'FontSize', 9.0, ...
        'VerticalAlignment', 'top', 'Interpreter', 'none');

    exportgraphics(fig, fullfile(outDir, 'FigP1_Permutation_Consistency.pdf'), ...
        'ContentType', 'vector');
    exportgraphics(fig, fullfile(outDir, 'FigP1_Permutation_Consistency.eps'), ...
        'ContentType', 'vector');
    exportgraphics(fig, fullfile(outDir, 'FigP1_Permutation_Consistency.jpg'), ...
        'Resolution', 600);
    close(fig);
end

function C = colors()
    C.agent = [0.000 0.447 0.741;
               0.850 0.325 0.098;
               0.929 0.694 0.125;
               0.494 0.184 0.556;
               0.466 0.674 0.188;
               0.301 0.745 0.933];
    C.blue = [0.000 0.360 0.660];
    C.red = [0.790 0.120 0.140];
    C.dark = [0.15 0.15 0.15];
end

%% ========================= data loading =========================
function d = load_case(caseName)
    S = load(fullfile('sim_results', [caseName, '_res.mat']));
    D = S.out;
    tRaw = D.agent1.time(:);
    numPts = 8000;
    numAgents = 6;
    t = linspace(tRaw(1), tRaw(end), numPts).';

    p0 = interp_vec2(D.p0, tRaw, t);
    pAgent = nan(numPts, 2, numAgents);
    rho = nan(numPts, numAgents);
    bounds = nan(numPts, 2, numAgents);
    for i = 1:numAgents
        pAgent(:,:,i) = interp_vec2(D.(sprintf('agent%d', i)), tRaw, t);
        rho(:,i) = interp_scalar(D.(sprintf('rho_e%d', i)), tRaw, t);
        bounds(:,:,i) = interp_vec2(D.(sprintf('B_rho%d', i)), tRaw, t);
    end

    switchTime = 50;
    if isfield(S, 'provenance') && isfield(S.provenance, 'switch_time')
        switchTime = S.provenance.switch_time;
    end
    if isfield(S, 'A_raw2')
        if isfield(S, 'beta2')
            activeAfter = active_from_graph(S.A_raw2, S.beta2);
        else
            activeAfter = any(abs(S.A_raw2), 2);
        end
    else
        activeAfter = [true true true true false false].';
    end
    activeAfter = logical(activeAfter(:).');

    validMask = true(numPts, numAgents);
    validMask(t >= switchTime, ~activeAfter) = false;
    minPairActive = compute_min_pair_distance(pAgent, validMask);

    if isfield(S, 'PERM_OLD_FROM_NEW')
        permOldFromNew = S.PERM_OLD_FROM_NEW;
    elseif isfield(S, 'provenance') && isfield(S.provenance, 'perm_old_from_new')
        permOldFromNew = S.provenance.perm_old_from_new;
    else
        permOldFromNew = 1:6;
    end

    d = struct();
    d.caseName = caseName;
    d.t = t;
    d.p0 = p0;
    d.pAgent = pAgent;
    d.rho = rho;
    d.bounds = bounds;
    d.switchTime = switchTime;
    d.activeAfter = activeAfter;
    d.validMask = validMask;
    d.minPairActive = minPairActive;
    d.permOldFromNew = permOldFromNew(:).';
end

function active = active_from_graph(A, beta)
    active = (sum(abs(A), 1).' + sum(abs(A), 2) + abs(beta(:))) > 0;
end

function y = compute_min_pair_distance(pAgent, validMask)
    numPts = size(pAgent, 1);
    y = nan(numPts, 1);
    for k = 1:numPts
        active = find(validMask(k,:));
        vals = nan(nchoosek(numel(active), 2), 1);
        c = 0;
        for a = 1:numel(active)
            for b = a+1:numel(active)
                c = c + 1;
                vals(c) = norm(pAgent(k,:,active(a)) - pAgent(k,:,active(b)));
            end
        end
        if c > 0
            y(k) = min(vals(1:c), [], 'omitnan');
        end
    end
end

function y = interp_scalar(sig, tRaw, tRef)
    if isfield(sig, 'time') && ~isempty(sig.time)
        t = sig.time(:);
    else
        t = linspace(tRaw(1), tRaw(end), numel(sig.signals.values)).';
    end
    raw = squeeze(sig.signals.values);
    y = interp1(t, raw(:), tRef, 'linear', 'extrap');
end

function y = interp_vec2(sig, tRaw, tRef)
    if isfield(sig, 'time') && ~isempty(sig.time)
        t = sig.time(:);
    else
        t = tRaw;
    end
    raw = force_to_Nx2(sig.signals.values);
    if numel(t) ~= size(raw, 1)
        t = linspace(tRaw(1), tRaw(end), size(raw, 1)).';
    end
    y = interp1(t, raw, tRef, 'linear', 'extrap');
end

function y = force_to_Nx2(v)
    sz = size(v);
    if ismatrix(v) && size(v,2) >= 2
        y = v(:,1:2);
    elseif ismatrix(v) && size(v,1) >= 2
        y = v(1:2,:).';
    elseif ndims(v) == 3 && sz(1) >= 2 && sz(2) == 1
        y = squeeze(v(1:2,1,:)).';
    elseif ndims(v) == 3 && sz(1) == 1 && sz(2) >= 2
        y = squeeze(v(1,1:2,:)).';
    else
        error('Unrecognized vector signal shape: [%s]', num2str(sz));
    end
end

%% ========================= style =========================
function set_plot_defaults()
    set(groot, 'defaultAxesFontName', 'Times New Roman');
    set(groot, 'defaultTextFontName', 'Times New Roman');
    set(groot, 'defaultLegendInterpreter', 'latex');
    set(groot, 'defaultTextInterpreter', 'latex');
    set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
end

function style_axes(ax)
    set(ax, 'TickDir', 'in', ...
        'LineWidth', 0.65, ...
        'XMinorTick', 'off', ...
        'YMinorTick', 'off', ...
        'MinorGridLineStyle', 'none', ...
        'FontSize', 9.5, ...
        'FontName', 'Times New Roman');
    ax.GridAlpha = 0.13;
end
