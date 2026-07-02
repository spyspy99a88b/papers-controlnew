function plot_join_publication_refined(caseName)
%PLOT_JOIN_PUBLICATION_REFINED Publication-style figures for the join case.

    if nargin < 1 || isempty(caseName)
        caseName = 'abl_M1_join5';
    end

    outDir = fullfile('figures_OE', [caseName, '_join_refined']);
    if ~exist(outDir, 'dir'), mkdir(outDir); end

    set(groot, 'defaultFigureVisible', 'off');
    set_join_defaults();

    d = load_join_case(caseName);
    C = join_colors();

    plot_join_trajectory(d, C, outDir);
    plot_join_observer(d, C, outDir);
    plot_join_ppc(d, C, outDir);
    plot_join_control(d, C, outDir);
    plot_join_safety(d, C, outDir);
    plot_join_combined_beautified(d, C, outDir);

    paper_metrics = compute_join_metrics(d, caseName);
    save(fullfile('sim_results', [caseName, '_paper_metrics.mat']), 'paper_metrics');

    close all;
    fprintf('Join-case refined figures generated in %s\n', outDir);
end

%% ========================= figures =========================
function plot_join_trajectory(d, C, outDir)
    fig = figure('Name', 'Join-case trajectory', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 13.3], 'Color', 'w');
    ax = axes(fig); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
    style_axes(ax);
    ax.GridAlpha = 0.14;

    plot(ax, d.p0(:,1), d.p0(:,2), 'k--', 'LineWidth', 2.0, ...
        'DisplayName', 'Target $p_0$');

    everActive = find(d.activeBefore | d.activeAfter);
    hAgents = gobjects(numel(everActive), 1);
    for q = 1:numel(everActive)
        i = everActive(q);
        valid = d.validMask(:,i);
        lw = 1.55 + 0.20*(i == 5);
        hAgents(q) = plot(ax, d.pAgent(valid,1,i), d.pAgent(valid,2,i), '-', ...
            'Color', C.agent(i,:), 'LineWidth', lw, ...
            'DisplayName', join_agent_label(i));
        k0 = find(valid, 1, 'first');
        k1 = find(valid, 1, 'last');
        scatter(ax, d.pAgent(k0,1,i), d.pAgent(k0,2,i), 22, C.agent(i,:), ...
            'filled', 'MarkerFaceAlpha', 0.72, 'HandleVisibility', 'off');
        scatter(ax, d.pAgent(k1,1,i), d.pAgent(k1,2,i), 38, C.agent(i,:), ...
            'o', 'LineWidth', 1.0, 'HandleVisibility', 'off');
    end

    snapTimes = [0 20 40 50 65 80];
    for s = 1:numel(snapTimes)
        [~, idx] = min(abs(d.t - snapTimes(s)));
        active = find(d.validMask(idx,:));
        pts = squeeze(d.pAgent(idx,:,active)).';
        if size(pts,1) >= 3
            ang = atan2(pts(:,2)-d.p0(idx,2), pts(:,1)-d.p0(idx,1));
            [~, order] = sort(ang);
            pts = pts(order,:);
            plot(ax, [pts(:,1); pts(1,1)], [pts(:,2); pts(1,2)], '-.', ...
                'Color', C.snapshot, 'LineWidth', 1.25, 'HandleVisibility', 'off');
        end
        plot(ax, d.p0(idx,1), d.p0(idx,2), 'p', 'Color', C.snapshot, ...
            'MarkerFaceColor', C.snapshot, 'MarkerSize', 8, 'HandleVisibility', 'off');
    end

    xlabel(ax, '$x$ (m)');
    ylabel(ax, '$y$ (m)');
    axis(ax, 'equal');
    xlim(ax, [-30 175]);
    ylim(ax, [-35 95]);
    legend(ax, 'Location', 'southoutside', 'NumColumns', 3, 'Box', 'off', ...
        'FontSize', 8.2);
    save_join_fig(fig, outDir, 'FigJ1_Trajectory_Join');
end

function plot_join_observer(d, C, outDir)
    fig = figure('Name', 'Join-case observer', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 18.0], 'Color', 'w');
    tl = tiledlayout(fig, 3, 1, 'Padding', 'compact', 'TileSpacing', 'compact');
    everActive = find(d.activeBefore | d.activeAfter);

    axErr = nexttile(tl, 1); hold(axErr, 'on'); box(axErr, 'on'); grid(axErr, 'on');
    style_axes(axErr);
    hAgents = gobjects(numel(everActive), 1);
    labels = cell(numel(everActive), 1);
    for q = 1:numel(everActive)
        i = everActive(q);
        valid = d.validMask(:,i);
        hAgents(q) = plot(axErr, d.t(valid), d.obsErr(valid,i), '-', ...
            'Color', C.agent(i,:), 'LineWidth', 1.15, ...
            'DisplayName', join_agent_label(i));
        labels{q} = join_agent_label(i);
    end
    xline(axErr, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.9, ...
        'HandleVisibility', 'off');
    ylabel(axErr, '$\|\hat{\mathbf p}_{0,i}-\mathbf p_0\|$ (m)');
    xlim(axErr, [0 80]);
    errTop = max(d.obsErr(:, everActive), [], 'all', 'omitnan');
    errTop = max(0.25, ceil(2.0 * 1.10 * errTop) / 2.0);
    ylim(axErr, [0 errTop]);

    axX = nexttile(tl, 2); hold(axX, 'on'); box(axX, 'on'); grid(axX, 'on');
    style_axes(axX);
    hTarget = plot(axX, d.t, d.p0(:,1), 'k--', 'LineWidth', 1.6, ...
        'DisplayName', 'Target');
    for i = everActive
        valid = d.validMask(:,i);
        plot(axX, d.t(valid), d.pHat(valid,1,i), '-', 'Color', C.agent(i,:), ...
            'LineWidth', 1.05, 'HandleVisibility', 'off');
    end
    xline(axX, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.9, ...
        'HandleVisibility', 'off');
    ylabel(axX, '$x$-coordinate (m)');
    xlim(axX, [0 80]);

    axY = nexttile(tl, 3); hold(axY, 'on'); box(axY, 'on'); grid(axY, 'on');
    style_axes(axY);
    plot(axY, d.t, d.p0(:,2), 'k--', 'LineWidth', 1.6, 'HandleVisibility', 'off');
    for i = everActive
        valid = d.validMask(:,i);
        plot(axY, d.t(valid), d.pHat(valid,2,i), '-', 'Color', C.agent(i,:), ...
            'LineWidth', 1.05, 'HandleVisibility', 'off');
    end
    xline(axY, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.9, ...
        'HandleVisibility', 'off');
    ylabel(axY, '$y$-coordinate (m)');
    xlabel(axY, 'Time (s)');
    xlim(axY, [0 80]);

    lgd = legend(axErr, [hTarget; hAgents], [{'Target'}; labels], ...
        'Orientation', 'horizontal', 'NumColumns', 3, 'Box', 'off', ...
        'FontSize', 8.0, 'Location', 'northeast');
    lgd.ItemTokenSize = [15 6];
    save_join_fig(fig, outDir, 'FigJ2_Observer_Join');
end

function plot_join_ppc(d, C, outDir)
    fig = figure('Name', 'Join-case PPC', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 17.2], 'Color', 'w');
    tl = tiledlayout(fig, 3, 2, 'Padding', 'compact', 'TileSpacing', 'compact');
    everActive = find(d.activeBefore | d.activeAfter);

    for q = 1:numel(everActive)
        i = everActive(q);
        ax = nexttile(tl, q); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
        style_axes(ax);
        valid = d.validMask(:,i);
        tt = d.t(valid);
        lower = d.bounds(valid,1,i);
        upper = d.bounds(valid,2,i);
        fill(ax, [tt; flipud(tt)], [lower; flipud(upper)], C.boundFill, ...
            'FaceAlpha', 0.35, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        hb = plot(ax, tt, lower, '--', 'Color', C.red, 'LineWidth', 0.9, ...
            'DisplayName', 'PPC bounds');
        plot(ax, tt, upper, '--', 'Color', C.red, 'LineWidth', 0.9, ...
            'HandleVisibility', 'off');
        hp = plot(ax, tt, d.rho(valid,i), '-', 'Color', C.agent(i,:), ...
            'LineWidth', 1.55, 'DisplayName', join_agent_label(i));
        xline(ax, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.8, ...
            'HandleVisibility', 'off');
        xlim(ax, [0 80]);
        ylim(ax, [-2 20]);
        legend(ax, [hp hb], {join_agent_label(i), 'PPC bounds'}, ...
            'Location', 'northeast', 'Box', 'off', 'FontSize', 6.8);
        if mod(q,2) == 1
            ylabel(ax, '$\rho_{e,i}$ (m)');
        end
        if q > 3
            xlabel(ax, 'Time (s)');
        end
    end

    axBlank = nexttile(tl, 6);
    axis(axBlank, 'off');
    save_join_fig(fig, outDir, 'FigJ3_PPC_Join');
end

function plot_join_control(d, C, outDir)
    fig = figure('Name', 'Join-case control inputs', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 13.2], 'Color', 'w');
    tl = tiledlayout(fig, 2, 1, 'Padding', 'compact', 'TileSpacing', 'compact');
    tauU = smoothdata(d.tauU, 1, 'movmean', 11);
    tauR = smoothdata(d.tauR, 1, 'movmean', 11);
    everActive = find(d.activeBefore | d.activeAfter);

    ax1 = nexttile(tl, 1); hold(ax1, 'on'); box(ax1, 'on'); grid(ax1, 'on');
    style_axes(ax1);
    hTau = gobjects(numel(everActive),1);
    for q = 1:numel(everActive)
        i = everActive(q);
        valid = d.validMask(:,i);
        hTau(q) = plot(ax1, d.t(valid), tauU(valid,i), ...
            'Color', C.agent(i,:), 'LineWidth', 1.0, ...
            'DisplayName', join_agent_label(i));
    end
    yline(ax1, d.tauULimit, 'r--', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    yline(ax1, -d.tauULimit, 'r--', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    xline(ax1, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
    xlim(ax1, [0 80]); ylim(ax1, [-1300 1300]);
    ax1.YTick = [-1300 -800 0 800 1300];
    ylabel(ax1, '$\tau_{u,i}$ (N)');

    ax2 = nexttile(tl, 2); hold(ax2, 'on'); box(ax2, 'on'); grid(ax2, 'on');
    style_axes(ax2);
    for i = everActive
        valid = d.validMask(:,i);
        plot(ax2, d.t(valid), tauR(valid,i), 'Color', C.agent(i,:), 'LineWidth', 1.0);
    end
    yline(ax2, d.tauRLimit, 'r--', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    yline(ax2, -d.tauRLimit, 'r--', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    xline(ax2, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.8, ...
        'HandleVisibility', 'off');
    xlim(ax2, [0 80]); ylim(ax2, 1.25 * [-d.tauRLimit d.tauRLimit]);
    xlabel(ax2, 'Time (s)'); ylabel(ax2, '$\tau_{r,i}$ (Nm)');

    lgd = legend(ax1, hTau, 'Orientation', 'horizontal', ...
        'NumColumns', 5, 'Box', 'off', 'FontSize', 7.8, ...
        'Location', 'northeast');
    lgd.ItemTokenSize = [14 6];
    save_join_fig(fig, outDir, 'FigJ4_ControlInputs_Join');
end

function plot_join_safety(d, C, outDir)
    fig = figure('Name', 'Join-case safety', 'Units', 'centimeters', ...
        'Position', [2, 2, 17.8, 10.7], 'Color', 'w');
    ax = axes(fig); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
    style_axes(ax);
    ax.GridAlpha = 0.14;

    patch(ax, [0 80 80 0], [9.65 9.65 10.35 10.35], ...
        C.red, 'FaceAlpha', 0.16, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    xline(ax, d.switchTime, '-.', 'Color', C.dark, 'LineWidth', 0.9, ...
        'HandleVisibility', 'off');

    pairColors = safety_pair_colors(size(d.pairDist, 2));
    hPairs = gobjects(size(d.pairDist, 2), 1);
    for k = 1:size(d.pairDist, 2)
        pair = d.pairs(k,:);
        hPairs(k) = plot(ax, d.t, d.pairDist(:,k), '-', ...
            'Color', [pairColors(k,:) 0.86], 'LineWidth', 1.05, ...
            'DisplayName', join_pair_label(pair, false));
    end
    text(ax, 1.0, 10.75, 'Safety limit $d_{\rm avoid}=10$ m', ...
        'Color', C.red, 'FontSize', 8.0, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    xlabel(ax, 'Time (s)');
    ylabel(ax, 'Inter-USV distance (m)');
    xlim(ax, [0 80]);
    ylim(ax, [8 62]);
    lgd = legend(ax, hPairs, 'Orientation', 'horizontal', 'NumColumns', 5, ...
        'Box', 'on', 'FontSize', 7.2, 'Color', [1 1 1], ...
        'EdgeColor', [0.38 0.40 0.42], 'LineWidth', 0.65);
    lgd.ItemTokenSize = [18 7];
    lgd.Units = 'normalized';
    lgd.Position = [0.260 0.790 0.500 0.100];
    save_join_fig(fig, outDir, 'FigJ5_Safety_Join');
end

function plot_join_combined_beautified(d, C, outDir)
    fig = figure('Name', 'Join-case combined beautified', ...
        'Units', 'centimeters', 'Position', [2, 2, 18.2, 20.5], ...
        'Color', 'w');

    left = 0.090;
    width = 0.875;
    everActive = find(d.activeBefore | d.activeAfter);

    axA = axes(fig, 'Position', [left, 0.675, width, 0.285]);
    hold(axA, 'on'); box(axA, 'on'); grid(axA, 'on');
    style_combined_axes(axA);
    plot(axA, d.p0(:,1), d.p0(:,2), 'k--', 'LineWidth', 1.85, ...
        'DisplayName', 'Target');
    hAgents = gobjects(numel(everActive), 1);
    agentLabels = cell(numel(everActive), 1);
    for q = 1:numel(everActive)
        i = everActive(q);
        valid = d.validMask(:,i);
        hAgents(q) = plot(axA, d.pAgent(valid,1,i), d.pAgent(valid,2,i), '-', ...
            'Color', C.agent(i,:), 'LineWidth', 1.25 + 0.22*(i == 5), ...
            'DisplayName', join_agent_label(i));
        k0 = find(valid, 1, 'first');
        k1 = find(valid, 1, 'last');
        scatter(axA, d.pAgent(k0,1,i), d.pAgent(k0,2,i), 20, C.agent(i,:), ...
            'filled', 'MarkerFaceAlpha', 0.72, 'HandleVisibility', 'off');
        scatter(axA, d.pAgent(k1,1,i), d.pAgent(k1,2,i), 34, C.agent(i,:), ...
            'o', 'LineWidth', 1.0, 'HandleVisibility', 'off');
        agentLabels{q} = join_agent_label(i);
    end

    snapTimes = [0 50 80];
    for s = 1:numel(snapTimes)
        [~, idx] = min(abs(d.t - snapTimes(s)));
        active = find(d.validMask(idx,:));
        pts = squeeze(d.pAgent(idx,:,active)).';
        if size(pts, 1) >= 3
            ang = atan2(pts(:,2) - d.p0(idx,2), pts(:,1) - d.p0(idx,1));
            [~, order] = sort(ang);
            pts = pts(order,:);
            plot(axA, [pts(:,1); pts(1,1)], [pts(:,2); pts(1,2)], '-.', ...
                'Color', C.snapshot, 'LineWidth', 1.05, 'HandleVisibility', 'off');
        end
    end
    [~, idxJoin] = min(abs(d.t - d.switchTime));
    joinPoint = squeeze(d.pAgent(idxJoin,:,5));
    text(axA, joinPoint(1), joinPoint(2) - 4.8, '$t=50$ s', ...
        'FontSize', 7.6, 'FontWeight', 'bold', ...
        'Color', C.agent(5,:), ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'top', ...
        'BackgroundColor', 'w', ...
        'Margin', 1.0);
    axis(axA, 'equal');
    xlim(axA, [-30 172]);
    ylim(axA, [-35 92]);
    xlabel(axA, '$x$ (m)');
    ylabel(axA, '$y$ (m)');
    add_panel_label_outside(fig, axA, '(a)');
    lgdA = legend(axA, 'Location', 'southeast', 'NumColumns', 3, ...
        'Box', 'off', 'FontSize', 7.2);
    lgdA.ItemTokenSize = [13 6];

    axB = axes(fig, 'Position', [left, 0.505, width, 0.115]);
    hold(axB, 'on'); box(axB, 'on'); grid(axB, 'on');
    style_combined_axes(axB);
    hObs = gobjects(numel(everActive), 1);
    obsLabels = cell(numel(everActive), 1);
    for q = 1:numel(everActive)
        i = everActive(q);
        valid = d.validMask(:,i);
        hObs(q) = plot(axB, d.t(valid), d.obsErr(valid,i), '-', ...
            'Color', C.agent(i,:), 'LineWidth', 1.08, ...
            'DisplayName', join_agent_label(i));
        obsLabels{q} = join_agent_label(i);
    end
    mark_switch(axB, d.switchTime, C.dark);
    errTop = max(d.obsErr(:, everActive), [], 'all', 'omitnan');
    errTop = max(0.25, ceil(2.0 * 1.10 * errTop) / 2.0);
    xlim(axB, [0 80]);
    axB.XTick = 0:20:80;
    ylim(axB, [0 errTop]);
    xlabel(axB, 'Time (s)');
    ylabel(axB, '$\|\hat{\mathbf p}_{0,i}-\mathbf p_0\|$ (m)');
    add_panel_label_outside(fig, axB, '(b)');
    lgdB = legend(axB, hObs, obsLabels, 'Location', 'northeast', ...
        'NumColumns', 5, 'Box', 'off', 'FontSize', 6.2);
    lgdB.ItemTokenSize = [10 4];

    axC = axes(fig, 'Position', [left, 0.310, width, 0.140]);
    hold(axC, 'on'); box(axC, 'on'); grid(axC, 'on');
    style_combined_axes(axC);
    patch(axC, [0 80 80 0], [9.65 9.65 10.35 10.35], ...
        C.red, 'FaceAlpha', 0.14, 'EdgeColor', 'none', 'HandleVisibility', 'off');
    pairColors = safety_pair_colors(size(d.pairDist, 2));
    hPairs = gobjects(size(d.pairDist, 2), 1);
    pairLabels = cell(size(d.pairDist, 2), 1);
    for k = 1:size(d.pairDist, 2)
        pair = d.pairs(k,:);
        hPairs(k) = plot(axC, d.t, d.pairDist(:,k), '-', ...
            'Color', pairColors(k,:), 'LineWidth', 0.90, ...
            'DisplayName', join_pair_label(pair, true));
        pairLabels{k} = join_pair_label(pair, true);
    end
    yline(axC, 10, 'r--', 'LineWidth', 1.05, 'HandleVisibility', 'off');
    mark_switch(axC, d.switchTime, C.dark);
    xlim(axC, [0 80]);
    axC.XTick = 0:20:80;
    ylim(axC, [8 64]);
    axC.YTick = [10 30 50];
    xlabel(axC, 'Time (s)');
    ylabel(axC, 'Inter-USV distance (m)');
    add_panel_label_outside(fig, axC, '(c)');
    text(axC, 2.0, 10.55, '$d_{\rm avoid}=10$ m', ...
        'Color', C.red, 'FontSize', 7.6, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    lgdC = legend(axC, hPairs, pairLabels, 'NumColumns', 5, ...
        'Location', 'northeast', 'Box', 'off', 'FontSize', 5.8);
    lgdC.ItemTokenSize = [10 4];

    ppcIds = [1 2 5];
    ppcY = 0.105;
    ppcH = 0.155;
    ppcGap = 0.055;
    ppcW = (width - 2*ppcGap) / 3;
    ppcAxes = gobjects(numel(ppcIds),1);
    for q = 1:numel(ppcIds)
        i = ppcIds(q);
        x0 = left + (q-1) * (ppcW + ppcGap);
        ax = axes(fig, 'Position', [x0, ppcY, ppcW, ppcH]);
        ppcAxes(q) = ax;
        hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
        style_combined_axes(ax);
        valid = d.validMask(:,i);
        tt = d.t(valid);
        lower = d.bounds(valid,1,i);
        upper = d.bounds(valid,2,i);
        fill(ax, [tt; flipud(tt)], [lower; flipud(upper)], C.boundFill, ...
            'FaceAlpha', 0.32, 'EdgeColor', 'none', 'HandleVisibility', 'off');
        hLower = plot(ax, tt, lower, '--', 'Color', C.red, 'LineWidth', 0.75, ...
            'HandleVisibility', 'off');
        plot(ax, tt, upper, '--', 'Color', C.red, 'LineWidth', 0.75, ...
            'HandleVisibility', 'off');
        hPpc = plot(ax, tt, d.rho(valid,i), '-', 'Color', C.agent(i,:), ...
            'LineWidth', 1.20);
        mark_switch(ax, d.switchTime, C.dark);
        if i == 5
            xlim(ax, [40 80]);
            ax.XTick = 40:20:80;
            localWindow = tt >= 40 & tt <= 80;
            rhoLocal = d.rho(valid,i);
            localVals = [lower(localWindow); upper(localWindow); rhoLocal(localWindow)];
            localMin = min(localVals, [], 'omitnan');
            localMax = max(localVals, [], 'omitnan');
            localSpan = max(localMax - localMin, 0.35);
            yLow = localMin - 0.18 * localSpan;
            yHigh = localMax + 0.28 * localSpan;
            ylim(ax, [yLow yHigh]);
            ax.YTickMode = 'auto';
        else
            xlim(ax, [0 80]);
            ax.XTick = 0:20:80;
            ylim(ax, [-2 20]);
            ax.YTick = [0 10 20];
        end
        ax.LineWidth = 0.55;
        xlabel(ax, 'Time (s)');
        ax.YTickLabelMode = 'auto';
        if q == 1
            add_panel_label_outside(fig, ax, '(d)');
        end
        lgdD = legend(ax, [hLower hPpc], ...
            {'PPC bounds', join_agent_label(i)}, ...
            'Location', 'northeast', 'Box', 'off', 'FontSize', 6.1);
        lgdD.ItemTokenSize = [10 4];
    end
    linkaxes(ppcAxes(1:2), 'x');
    add_shared_vertical_label(fig, left - 0.052, ppcY + 0.5*ppcH, ...
        '$\rho_{e,i}$ (m)');

    save_join_fig(fig, outDir, 'FigJ6_Join_Combined');
end

function label = join_agent_label(i)
    if i == 5
        label = 'USV$_{\rm new}$';
    else
        label = sprintf('USV%d', i);
    end
end

function label = join_pair_label(pair, compact)
    if nargin < 2
        compact = false;
    end
    if compact
        a = compact_join_agent_label(pair(1));
        b = compact_join_agent_label(pair(2));
    else
        a = join_agent_label(pair(1));
        b = join_agent_label(pair(2));
    end
    label = sprintf('%s--%s', a, b);
end

function label = compact_join_agent_label(i)
    if i == 5
        label = 'new';
    else
        label = sprintf('%d', i);
    end
end

%% ========================= data and metrics =========================
function d = load_join_case(caseName)
    S = load(fullfile('sim_results', [caseName, '_res.mat']));
    D = S.out;
    tRaw = D.agent1.time(:);
    numPts = 8000;
    t = linspace(tRaw(1), tRaw(end), numPts).';
    numAgents = 6;

    p0 = interp_vec2(D.p0, tRaw, t);
    pAgent = nan(numPts, 2, numAgents);
    pHat = nan(numPts, 2, numAgents);
    rho = nan(numPts, numAgents);
    bounds = nan(numPts, 2, numAgents);
    tauU = nan(numPts, numAgents);
    tauR = nan(numPts, numAgents);
    for i = 1:numAgents
        pAgent(:,:,i) = interp_vec2(D.(sprintf('agent%d', i)), tRaw, t);
        pHat(:,:,i) = interp_vec2(D.(sprintf('p_hat_%d', i)), tRaw, t);
        rho(:,i) = interp_scalar(D.(sprintf('rho_e%d', i)), tRaw, t);
        bounds(:,:,i) = interp_vec2(D.(sprintf('B_rho%d', i)), tRaw, t);
        tauU(:,i) = interp_scalar(D.(sprintf('t_u%d', i)), tRaw, t);
        tauR(:,i) = interp_scalar(D.(sprintf('t_r%d', i)), tRaw, t);
    end

    switchTime = getfield_default(S.provenance, 'switch_time', 50);
    tauLimits = getfield_default(S.provenance, 'tau_limits', struct('u', 800, 'r', 400));
    if isfield(S, 'A_raw1') && isfield(S, 'A_raw2')
        beta1 = getfield_default(S, 'beta1', zeros(6,1));
        beta2 = getfield_default(S, 'beta2', zeros(6,1));
        activeBefore = active_from_graph(S.A_raw1, beta1);
        activeAfter = active_from_graph(S.A_raw2, beta2);
    else
        activeBefore = [true true true true false false].';
        activeAfter = [true true true true true false].';
    end
    activeBefore = activeBefore(:).';
    activeAfter = activeAfter(:).';

    validMask = false(numPts, numAgents);
    validMask(t < switchTime, activeBefore) = true;
    validMask(t >= switchTime, activeAfter) = true;

    obsErr = nan(numPts, numAgents);
    for i = 1:numAgents
        obsErr(:,i) = vecnorm(pHat(:,:,i) - p0, 2, 2);
    end
    obsErr(~validMask) = NaN;

    [pairDist, minPair, pairs] = pair_distances(pAgent, validMask);

    d = struct();
    d.t = t;
    d.p0 = p0;
    d.pAgent = pAgent;
    d.pHat = pHat;
    d.rho = rho;
    d.bounds = bounds;
    d.tauU = tauU;
    d.tauR = tauR;
    d.tauULimit = tauLimits.u;
    d.tauRLimit = tauLimits.r;
    d.activeBefore = activeBefore;
    d.activeAfter = activeAfter;
    d.switchTime = switchTime;
    d.validMask = validMask;
    d.obsErr = obsErr;
    d.pairDist = pairDist;
    d.pairs = pairs;
    d.minPairActive = minPair;
end

function paper_metrics = compute_join_metrics(d, caseName)
    activeWindow = d.validMask;
    ppcViolation = -inf;
    for i = 1:6
        valid = activeWindow(:,i);
        if any(valid)
            lower = d.bounds(valid,1,i);
            upper = d.bounds(valid,2,i);
            err = d.rho(valid,i);
            ppcViolation = max(ppcViolation, max([err - upper; lower - err]));
        end
    end

    post = d.t >= d.switchTime;
    activePost = d.activeAfter;
    tauUPost = d.tauU(post, activePost);
    tauRPost = d.tauR(post, activePost);
    satU = abs(tauUPost) >= 0.999*d.tauULimit;
    satR = abs(tauRPost) >= 0.999*d.tauRLimit;

    paper_metrics = struct();
    paper_metrics.modelName = caseName;
    paper_metrics.switch_time = d.switchTime;
    paper_metrics.active_before = d.activeBefore;
    paper_metrics.active_after = d.activeAfter;
    paper_metrics.min_actual_distance = min(d.minPairActive, [], 'omitnan');
    paper_metrics.max_ppc_violation_plotted = ppcViolation;
    paper_metrics.max_abs_tau_u_postjoin = max(abs(tauUPost), [], 'all');
    paper_metrics.max_abs_tau_r_postjoin = max(abs(tauRPost), [], 'all');
    paper_metrics.saturation_ratio_postjoin = mean([satU(:); satR(:)]);
    paper_metrics.max_obs_error_postjoin = max(d.obsErr(post, activePost), [], 'all', 'omitnan');
end

function active = active_from_graph(A, beta)
    active = (sum(abs(A), 1).' + sum(abs(A), 2) + abs(beta(:))) > 0;
end

function [pairDist, minPair, pairs] = pair_distances(pAgent, validMask)
    everActive = find(any(validMask, 1));
    pairs = nchoosek(everActive, 2);
    numPts = size(pAgent, 1);
    pairDist = nan(numPts, size(pairs, 1));
    for k = 1:size(pairs, 1)
        i = pairs(k,1);
        j = pairs(k,2);
        dist = vecnorm(pAgent(:,:,i) - pAgent(:,:,j), 2, 2);
        dist(~(validMask(:,i) & validMask(:,j))) = NaN;
        pairDist(:,k) = dist;
    end
    minPair = min(pairDist, [], 2, 'omitnan');
end

function value = getfield_default(S, fieldName, defaultValue)
    if isfield(S, fieldName)
        value = S.(fieldName);
    else
        value = defaultValue;
    end
end

%% ========================= signal helpers =========================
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
function C = join_colors()
    C.agent = [0.000 0.447 0.741;
               0.850 0.325 0.098;
               0.929 0.694 0.125;
               0.494 0.184 0.556;
               0.120 0.620 0.460;
               0.560 0.560 0.560];
    C.red = [0.790 0.120 0.140];
    C.dark = [0.15 0.15 0.15];
    C.snapshot = [0.78 0.05 0.08];
    C.boundFill = [0.82 0.86 0.90];
end

function colors = safety_pair_colors(n)
    palette = [0.00 0.45 0.70;
               0.90 0.62 0.00;
               0.00 0.62 0.45;
               0.84 0.37 0.00;
               0.34 0.71 0.91;
               0.80 0.47 0.65;
               0.73 0.68 0.08;
               0.13 0.29 0.54;
               0.65 0.20 0.32;
               0.32 0.56 0.27];
    colors = palette(1:min(n, size(palette,1)), :);
    if n > size(palette,1)
        colors = interp1(1:size(palette,1), palette, ...
            linspace(1, size(palette,1), n), 'pchip');
    end
end

function set_join_defaults()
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
        'FontSize', 10.0, ...
        'FontName', 'Times New Roman');
    ax.GridAlpha = 0.13;
end

function style_combined_axes(ax)
    set(ax, 'TickDir', 'in', ...
        'LineWidth', 0.65, ...
        'XMinorTick', 'off', ...
        'YMinorTick', 'off', ...
        'MinorGridLineStyle', 'none', ...
        'FontSize', 8.6, ...
        'FontName', 'Times New Roman');
    ax.GridAlpha = 0.13;
end

function mark_switch(ax, switchTime, lineColor)
    xline(ax, switchTime, '-.', 'Color', lineColor, 'LineWidth', 0.82, ...
        'HandleVisibility', 'off');
end

function add_panel_label_outside(fig, ax, labelText)
    pos = ax.Position;
    x = pos(1) + 0.002;
    y = min(0.972, pos(2) + pos(4) + 0.004);
    annotation(fig, 'textbox', [x, y, 0.040, 0.024], ...
        'String', labelText, ...
        'Interpreter', 'none', ...
        'FontName', 'Times New Roman', ...
        'FontSize', 11.0, ...
        'FontWeight', 'bold', ...
        'EdgeColor', 'none', ...
        'BackgroundColor', 'none', ...
        'Margin', 0, ...
        'HorizontalAlignment', 'left', ...
        'VerticalAlignment', 'bottom', ...
        'FitBoxToText', 'on');
end

function add_shared_vertical_label(fig, x, y, labelText)
    axLabel = axes(fig, 'Position', [0 0 1 1], ...
        'Visible', 'off', 'HitTest', 'off');
    xlim(axLabel, [0 1]);
    ylim(axLabel, [0 1]);
    text(axLabel, x, y, labelText, ...
        'Units', 'normalized', ...
        'Interpreter', 'latex', ...
        'FontName', 'Times New Roman', ...
        'FontSize', 8.6, ...
        'Rotation', 90, ...
        'HorizontalAlignment', 'center', ...
        'VerticalAlignment', 'middle');
end

function save_join_fig(fig, outDir, baseName)
    exportgraphics(fig, fullfile(outDir, [baseName, '.eps']), 'ContentType', 'vector');
    exportgraphics(fig, fullfile(outDir, [baseName, '.jpg']), 'Resolution', 600);
    exportgraphics(fig, fullfile(outDir, [baseName, '.pdf']), 'ContentType', 'image', 'Resolution', 600);
end
