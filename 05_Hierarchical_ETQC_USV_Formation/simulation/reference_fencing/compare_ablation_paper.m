function summaryTbl = compare_ablation_paper(modelList, labels, layoutMode)
%COMPARE_ABLATION_PAPER Layer-wise ablation comparison against Proposed.
%
% This comparison is intentionally not a single generic metric plot.
% Each ablation is compared with the complete method using the signal that best
% exposes the ablated layer:
%   A1: observer recovery after the topology switch
%   A2: formation/guidance tracking after fixed assignment
%   A3: PPC violation and saturation demand under rigid bounds
%
% Outputs:
%   figures_OE/Comparison_Ablation/FigC1_Observer_Proposed_vs_A1.*
%   figures_OE/Comparison_Ablation/FigC2_Guidance_Proposed_vs_A2.*
%   figures_OE/Comparison_Ablation/FigC3_RigidPPC_Proposed_vs_A3.*
%   figures_OE/Comparison_Ablation/FigC4_Ablation_Summary.*
%   sim_results/ablation_compare_summary.csv
%   sim_results/ablation_compare_summary.mat

    if nargin < 1 || isempty(modelList)
        modelList = {'abl_M1_proposed', ...
                     'abl_M2_fixedObserver', ...
                     'abl_M3_fixedGuidance', ...
                     'abl_M4_rigidPPC'};
    end
    if nargin < 2 || isempty(labels)
        labels = {'Proposed', ...
                  'A1 without restart gain', ...
                  'A2 fixed assignment', ...
                  'A3 rigid PPC'};
    end
    if nargin < 3 || isempty(layoutMode)
        layoutMode = 'pairwise';
    end

    outDir = fullfile('figures_OE', 'Comparison_Ablation');
    if ~exist(outDir, 'dir')
        mkdir(outDir);
    end
    if ~exist('sim_results', 'dir')
        mkdir('sim_results');
    end

    set(groot, 'defaultFigureVisible', 'off');
    set_plot_defaults();

    colors = [0.070, 0.260, 0.460;
              0.640, 0.195, 0.150;
              0.075, 0.480, 0.420;
              0.380, 0.235, 0.620];
    styles = {'-', '--', '--', '--'};

    data = load_ablation_case(modelList{1}, labels{1});
    data(numel(modelList), 1) = data;
    for k = 2:numel(modelList)
        data(k) = load_ablation_case(modelList{k}, labels{k});
    end

    summaryTbl = build_summary_table(data);
    writetable(summaryTbl, fullfile('sim_results', 'ablation_compare_summary.csv'));
    save(fullfile('sim_results', 'ablation_compare_summary.mat'), ...
        'data', 'summaryTbl', 'modelList', 'labels');

    if strcmpi(layoutMode, 'compact')
        plot_ablation_threepanel(data, colors, styles, outDir);
        plot_rigid_ppc_pair(data, colors, styles, outDir);
        plot_rigid_ppc_pair_fulltime(data, colors, styles, outDir);
        plot_overall_profile(summaryTbl, colors, outDir);
    else
        plot_observer_pair(data, colors, styles, outDir);
        plot_guidance_pair(data, colors, styles, outDir);
        plot_rigid_ppc_pair(data, colors, styles, outDir);
        plot_ablation_h123_vertical(data, colors, styles, outDir);
        plot_ablation_summary(summaryTbl, colors, outDir);
    end

    fprintf('Ablation comparison generated in %s\n', outDir);
    disp(summaryTbl);
end

%% ========================= plotting =========================
function plot_observer_pair(data, colors, styles, outDir)
    fig = figure('Name', 'Proposed vs A1 observer', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 10.2]);
    ax = axes(fig); hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on'); style_axes(ax);
    win = data(1).t >= 45 & data(1).t <= 70;
    plot(ax, data(1).t(win), data(1).obsMaxActive(win), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 2.2, ...
        'DisplayName', 'Proposed');
    plot(ax, data(2).t(win), data(2).obsMaxActive(win), ...
        'Color', colors(2,:), 'LineStyle', styles{2}, 'LineWidth', 2.2, ...
        'DisplayName', 'A1 without restart gain');
    xline(ax, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 1.0, 'HandleVisibility', 'off');
    xlabel(ax, 'Time (s)'); ylabel(ax, 'Max active observer error (m)');
    xlim(ax, [45 70]); ylim(ax, [0 0.25]);
    legend(ax, 'Location', 'northeast', 'Box', 'off');
    save_compare_fig(fig, outDir, 'FigC1_Observer_Proposed_vs_A1');
end

function plot_guidance_pair(data, colors, styles, outDir)
    fig = figure('Name', 'Proposed vs A2 guidance', 'Units', 'centimeters', ...
        'Position', [2, 2, 16.8, 13.5]);
    tl = tiledlayout(fig, 2, 1, 'Padding', 'compact', 'TileSpacing', 'compact');
    win = data(1).t >= 45 & data(1).t <= 80;

    ax1 = nexttile(tl, 1); hold(ax1, 'on'); grid(ax1, 'on'); box(ax1, 'on'); style_axes(ax1);
    plot(ax1, data(1).t(win), data(1).formMaxActive(win), 'Color', colors(1,:), ...
        'LineStyle', styles{1}, 'LineWidth', 2.1, 'DisplayName', 'Proposed');
    plot(ax1, data(3).t(win), data(3).formMaxActive(win), 'Color', colors(3,:), ...
        'LineStyle', styles{3}, 'LineWidth', 2.1, 'DisplayName', 'A2 fixed assignment');
    xline(ax1, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], 'HandleVisibility', 'off');
    ylabel(ax1, 'Max formation error (m)'); xlim(ax1, [45 80]);
    legend(ax1, 'Location', 'northeast', 'Box', 'off');

    ax2 = nexttile(tl, 2); hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on'); style_axes(ax2);
    plot(ax2, data(1).t(win), data(1).pairSpreadActive(win), 'Color', colors(1,:), ...
        'LineStyle', styles{1}, 'LineWidth', 2.1);
    plot(ax2, data(3).t(win), data(3).pairSpreadActive(win), 'Color', colors(3,:), ...
        'LineStyle', styles{3}, 'LineWidth', 2.1);
    xline(ax2, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], 'HandleVisibility', 'off');
    xlabel(ax2, 'Time (s)'); ylabel(ax2, 'Active pair-distance spread (m)');
    xlim(ax2, [45 80]);
    save_compare_fig(fig, outDir, 'FigC2_Guidance_Proposed_vs_A2');
end

function plot_rigid_ppc_pair(data, ~, ~, outDir)
    fig = figure('Name', 'Active USV PPC responses', 'Units', 'centimeters', ...
        'Position', [1.2, 2, 25.0, 13.0]);
    plot_ppc_active_four_panel(fig, data, 'FigC3_RigidPPC_Proposed_vs_A3', outDir);
end

function plot_rigid_ppc_pair_fulltime(data, ~, ~, outDir)
    fig = figure('Name', 'Active USV PPC responses full time', ...
        'Units', 'centimeters', 'Position', [1.2, 2, 25.0, 13.0]);
    plot_ppc_active_four_panel(fig, data, 'FigC3_RigidPPC_Proposed_vs_A3_FullTime', outDir);
end

function plot_ablation_h123_vertical(data, colors, styles, outDir)
    fig = figure('Name', 'Vertical ablation H1-H2-H3', ...
        'Units', 'centimeters', 'Position', [1.4 1.2 17.4 23.8], 'Color', 'w');

    labelOpts = {'Units', 'normalized', 'FontName', 'Times New Roman', ...
        'FontWeight', 'bold', 'FontSize', 11, 'Interpreter', 'none', ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
        'Clipping', 'off'};
    left = 0.095;
    fullW = 0.875;
    axH = 0.220;

    % (a) Observer layer: gain reset after the active-set reduction.
    ax1 = axes(fig, 'Units', 'normalized', 'Position', [left 0.725 fullW axH]);
    hold(ax1, 'on'); grid(ax1, 'on'); box(ax1, 'on'); style_axes(ax1);
    winA = data(1).t >= 49 & data(1).t <= 58;
    patch(ax1, [50 55 55 50], [0 0 0.25 0.25], [0.90 0.95 1.00], ...
        'EdgeColor', 'none', 'FaceAlpha', 0.55, ...
        'HandleVisibility', 'off');
    plot(ax1, data(1).t(winA), data(1).obsMaxActive(winA), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 1.3, ...
        'DisplayName', 'Proposed');
    plot(ax1, data(2).t(winA), data(2).obsMaxActive(winA), ...
        'Color', colors(2,:), 'LineStyle', styles{2}, 'LineWidth', 1.3, ...
        'DisplayName', 'A1 without restart gain');
    xline(ax1, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 0.65, 'HandleVisibility', 'off');
    text(ax1, -0.075, 1.045, '(a)', labelOpts{:});
    xlabel(ax1, 'Time (s)');
    ylabel(ax1, 'Max active observer error (m)');
    xlim(ax1, [49 58]);
    ylim(ax1, [0 0.25]);
    ax1.XTick = [50 54 58];
    ax1.YTick = [0 0.125 0.25];
    text(ax1, 52.5, 0.234, 'recovery window', ...
        'FontSize', 7.2, 'Color', [0.18 0.34 0.54], ...
        'HorizontalAlignment', 'center', 'VerticalAlignment', 'top');
    text(ax1, 55.05, 0.020, 'recovered', ...
        'FontSize', 7.2, 'Color', colors(1,:), ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    text(ax1, 56.45, 0.092, 'residual error', ...
        'FontSize', 7.2, 'Color', colors(2,:), ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    lgd1 = legend(ax1, 'Location', 'northeast', 'Box', 'off', 'FontSize', 7.0);
    lgd1.ItemTokenSize = [12 5];

    % (b) Guidance layer: minimum active distance shows the safety margin directly.
    ax2 = axes(fig, 'Units', 'normalized', 'Position', [left 0.455 fullW axH]);
    hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on'); style_axes(ax2);
    winB = data(1).t >= 45 & data(1).t <= 70;
    patch(ax2, [45 70 70 45], [8 8 10 10], [1.00 0.90 0.90], ...
        'EdgeColor', 'none', 'FaceAlpha', 0.65, ...
        'HandleVisibility', 'off');
    hProp = plot(ax2, data(1).t(winB), data(1).pairMinActive(winB), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 1.3, ...
        'DisplayName', 'Proposed');
    hA2 = plot(ax2, data(3).t(winB), data(3).pairMinActive(winB), ...
        'Color', colors(3,:), 'LineStyle', styles{3}, 'LineWidth', 1.3, ...
        'DisplayName', 'A2 fixed assignment');
    yline(ax2, 10, '--', 'Color', [0.78 0.12 0.10], ...
        'LineWidth', 0.8, 'HandleVisibility', 'off');
    xline(ax2, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 0.65, 'HandleVisibility', 'off');
    text(ax2, -0.075, 1.045, '(b)', labelOpts{:});
    text(ax2, 45.55, 9.55, '$d_{\rm avoid}=10$ m', ...
        'Color', [0.78 0.12 0.10], 'FontSize', 8.0, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top');
    xlabel(ax2, 'Time (s)');
    ylabel(ax2, 'Min. inter-USV distance (m)');
    xlim(ax2, [45 70]);
    ylim(ax2, [8 24]);
    ax2.XTick = [45 50 55 60 65 70];
    ax2.YTick = [8 16 24];
    text(ax2, 51.1, 9.05, 'safety violation', ...
        'FontSize', 7.2, 'Color', [0.78 0.12 0.10], ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    text(ax2, 60.2, 19.4, 'above margin', ...
        'FontSize', 7.2, 'Color', colors(1,:), ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
    lgd2 = legend(ax2, [hProp hA2], ...
        {'Proposed', 'A2 fixed assignment'}, ...
        'Location', 'northeast', 'Box', 'off', 'FontSize', 7.0);
    lgd2.ItemTokenSize = [12 5];

    plot_ppc_triplet_block(fig, data, [1 2 3], labelOpts);

    exportgraphics(fig, fullfile(outDir, 'FigH123_Ablation_Combined.pdf'), ...
        'ContentType', 'vector');
    save_compare_fig(fig, outDir, 'FigH123_Ablation_Combined');
end

function plot_ppc_triplet_block(fig, data, agentIdx, labelOpts)
    cY = 0.125;
    cH = 0.255;
    left = 0.095;
    gap = 0.045;
    colW = (0.875 - 2*gap) / 3;
    Cenv = [0.80 0.90 0.97];
    Cbound = [0.11 0.39 0.68];
    Cprop = [0.015 0.250 0.500;
             0.030 0.370 0.650;
             0.070 0.505 0.745];
    Ca3 = [0.285 0.105 0.455;
           0.420 0.160 0.585;
           0.555 0.260 0.700];
    win = data(1).t >= 0 & data(1).t <= 80;
    zoomWin = data(1).t >= 45 & data(1).t <= 75;
    mainXLim = [0 80];
    refIdx = agentIdx(min(2, numel(agentIdx)));
    refValidProposed = data(1).activeMask(win, refIdx);
    refValidA3 = data(4).activeMask(win, refIdx);
    refLower = mask_inactive(data(1).bounds(win, 1, refIdx), refValidProposed);
    refUpper = mask_inactive(data(1).bounds(win, 2, refIdx), refValidProposed);
    refProposed = mask_inactive(data(1).rho(win, refIdx), refValidProposed);
    refA3 = mask_inactive(data(4).rho(win, refIdx), refValidA3);
    refYMain = local_ppc_ylim(refLower, refUpper, refProposed, refA3);
    mainYLim = [refYMain(1), max(15, refYMain(2))];

    for k = 1:numel(agentIdx)
        i = agentIdx(k);
        ax = axes(fig, 'Units', 'normalized', ...
            'Position', [left + (k-1)*(colW + gap), cY, colW, cH]);
        hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on'); style_axes(ax);
        style_small_axes(ax);
        t = data(1).t(win);
        validProposed = data(1).activeMask(win, i);
        validA3 = data(4).activeMask(win, i);
        lower = mask_inactive(data(1).bounds(win, 1, i), validProposed);
        upper = mask_inactive(data(1).bounds(win, 2, i), validProposed);
        proposed = mask_inactive(data(1).rho(win, i), validProposed);
        a3 = mask_inactive(data(4).rho(win, i), validA3);

        fill_valid_envelope(ax, t, lower, upper, Cenv);
        plot(ax, t, upper, '-', 'Color', Cbound, 'LineWidth', 0.7, ...
            'HandleVisibility', 'off');
        plot(ax, t, lower, '-', 'Color', Cbound, 'LineWidth', 0.7, ...
            'HandleVisibility', 'off');
        hProposed = plot(ax, t, proposed, '-', 'Color', Cprop(k,:), ...
            'LineWidth', 1.15, 'DisplayName', sprintf('USV%d Proposed', i));
        hA3 = plot(ax, data(4).t(win), a3, '--', 'Color', Ca3(k,:), ...
            'LineWidth', 0.95, 'DisplayName', sprintf('USV%d A3 rigid PPC', i));
        xline(ax, data(1).switchTime, '-.', 'Color', [0.20 0.20 0.20], ...
            'LineWidth', 0.65, 'HandleVisibility', 'off');
        xlim(ax, mainXLim);
        ylim(ax, mainYLim);
        ax.XTick = 0:20:80;
        ax.YTick = sparse_ticks(mainYLim, 3);
        if k == 1
            text(ax, -0.140, 1.075, '(c)', labelOpts{:});
        end
        xlabel(ax, 'Time (s)');
        if k == 1
            ylabel(ax, '$\rho_i$ (m)');
        end
        lgd = legend(ax, [hProposed hA3], ...
            {sprintf('USV%d Proposed', i), sprintf('USV%d A3 rigid PPC', i)}, ...
            'Location', 'northeast', 'Box', 'off', 'FontSize', 5.7);
        lgd.ItemTokenSize = [9 4];
        plot_ppc_inset(fig, ax, data, i, zoomWin, Cenv, Cbound, Cprop(k,:), Ca3(k,:));
    end
end

function plot_ppc_active_four_panel(fig, data, baseName, outDir)
    tl = tiledlayout(fig, 1, 4, 'Padding', 'compact', 'TileSpacing', 'compact');
    tl.Units = 'normalized';
    tl.Position = [0.045 0.175 0.935 0.685];
    Cenv = [0.80 0.90 0.97];
    Cbound = [0.11 0.39 0.68];
    Cprop = [0.015 0.250 0.500;
             0.030 0.370 0.650;
             0.070 0.505 0.745;
             0.315 0.640 0.825];
    Ca3 = [0.285 0.105 0.455;
           0.420 0.160 0.585;
           0.555 0.260 0.700;
           0.680 0.405 0.780];
    win = data(1).t >= 0 & data(1).t <= 80;
    zoomWin = data(1).t >= 45 & data(1).t <= 75;
    mainXLim = [0 80];
    refIdx = 2;
    refValidProposed = data(1).activeMask(win, refIdx);
    refValidA3 = data(4).activeMask(win, refIdx);
    refLower = mask_inactive(data(1).bounds(win, 1, refIdx), refValidProposed);
    refUpper = mask_inactive(data(1).bounds(win, 2, refIdx), refValidProposed);
    refProposed = mask_inactive(data(1).rho(win, refIdx), refValidProposed);
    refA3 = mask_inactive(data(4).rho(win, refIdx), refValidA3);
    refYMain = local_ppc_ylim(refLower, refUpper, refProposed, refA3);
    mainYLim = [refYMain(1), max(15, refYMain(2))];
    panelAxes = gobjects(4, 1);
    for i = 1:4
        ax = nexttile(tl, i);
        panelAxes(i) = ax;
        hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on'); style_axes(ax);
        t = data(1).t(win);
        validProposed = data(1).activeMask(win, i);
        validA3 = data(4).activeMask(win, i);
        lower = mask_inactive(data(1).bounds(win, 1, i), validProposed);
        upper = mask_inactive(data(1).bounds(win, 2, i), validProposed);
        proposed = mask_inactive(data(1).rho(win, i), validProposed);
        a3 = mask_inactive(data(4).rho(win, i), validA3);

        fill_valid_envelope(ax, t, lower, upper, Cenv);
        plot(ax, t, upper, '-', 'Color', Cbound, 'LineWidth', 0.9, ...
            'HandleVisibility', 'off');
        plot(ax, t, lower, '-', 'Color', Cbound, 'LineWidth', 0.9, ...
            'HandleVisibility', 'off');
        hProposed = plot(ax, t, proposed, '-', 'Color', Cprop(i,:), ...
            'LineWidth', 1.9, 'DisplayName', sprintf('USV%d Proposed', i));
        hA3 = plot(ax, data(4).t(win), a3, '--', 'Color', Ca3(i,:), ...
            'LineWidth', 1.15, 'DisplayName', sprintf('USV%d A3 rigid PPC', i));
        xline(ax, data(1).switchTime, '-.', 'Color', [0.20 0.20 0.20], ...
            'LineWidth', 0.8, 'HandleVisibility', 'off');
        xlim(ax, mainXLim);
        ylim(ax, mainYLim);
        lgd = legend(ax, [hProposed hA3], ...
            {sprintf('USV%d Proposed', i), sprintf('USV%d A3 rigid PPC', i)}, ...
            'Location', 'northeast', 'Box', 'off', 'FontSize', 6.3);
        lgd.ItemTokenSize = [11 5];
        if i == 1
            ylabel(ax, '$\rho_i$ (m)');
        end
        plot_ppc_inset(fig, ax, data, i, zoomWin, Cenv, Cbound, Cprop(i,:), Ca3(i,:));
    end
    annotation(fig, 'textbox', [0.45 0.055 0.12 0.045], ...
        'String', 'Time (s)', 'Interpreter', 'latex', 'EdgeColor', 'none', ...
        'HorizontalAlignment', 'center', 'FontName', 'Times New Roman', ...
        'FontSize', 11);
    save_compare_fig(fig, outDir, baseName);
end

function plot_ppc_inset(fig, parentAx, data, i, zoomWin, Cenv, Cbound, Cprop, Ca3)
    drawnow;
    xRange = [20 45];
    yRange = [8.5 18.5];
    insetPosition = data_rect_to_position(parentAx, xRange, yRange);
    ax = axes(fig, 'Units', 'normalized', 'Position', insetPosition, ...
        'ActivePositionProperty', 'position');
    hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on'); style_axes(ax);
    style_small_axes(ax);
    ax.Color = [1 1 1];

    t = data(1).t(zoomWin);
    validProposed = data(1).activeMask(zoomWin, i);
    validA3 = data(4).activeMask(zoomWin, i);
    lower = mask_inactive(data(1).bounds(zoomWin, 1, i), validProposed);
    upper = mask_inactive(data(1).bounds(zoomWin, 2, i), validProposed);
    proposed = mask_inactive(data(1).rho(zoomWin, i), validProposed);
    a3 = mask_inactive(data(4).rho(zoomWin, i), validA3);

    fill_valid_envelope(ax, t, lower, upper, Cenv);
    plot(ax, t, upper, '-', 'Color', Cbound, 'LineWidth', 0.55, 'HandleVisibility', 'off');
    plot(ax, t, lower, '-', 'Color', Cbound, 'LineWidth', 0.55, 'HandleVisibility', 'off');
    plot(ax, t, proposed, '-', 'Color', Cprop, 'LineWidth', 0.85, 'HandleVisibility', 'off');
    plot(ax, data(4).t(zoomWin), a3, '--', 'Color', Ca3, 'LineWidth', 0.70, ...
        'HandleVisibility', 'off');
    xlim(ax, [45 75]);
    yLimits = local_ppc_ylim(lower, upper, proposed, a3);
    ylim(ax, yLimits);
    ax.FontSize = 5.0;
    ax.XTick = [45 60 75];
    ax.YTick = sparse_ticks(yLimits, 3);
    ax.XTickLabelMode = 'auto';
    ax.YTickLabelMode = 'auto';
    xtickformat(ax, '%.0f');
    ytickformat(ax, '%.2g');
    ax.TickDir = 'in';
    if isprop(ax, 'PositionConstraint')
        ax.PositionConstraint = 'innerposition';
    end
    ax.Position = insetPosition;
end

function position = data_rect_to_position(parentAx, xRange, yRange)
    if isprop(parentAx, 'InnerPosition')
        parentPos = parentAx.InnerPosition;
    else
        parentPos = parentAx.Position;
    end
    parentX = xlim(parentAx);
    parentY = ylim(parentAx);
    x0 = parentPos(1) + (xRange(1) - parentX(1)) / diff(parentX) * parentPos(3);
    x1 = parentPos(1) + (xRange(2) - parentX(1)) / diff(parentX) * parentPos(3);
    if isempty(yRange)
        y0 = parentPos(2);
        y1 = parentPos(2) + parentPos(4);
    else
        y0 = parentPos(2) + (yRange(1) - parentY(1)) / diff(parentY) * parentPos(4);
        y1 = parentPos(2) + (yRange(2) - parentY(1)) / diff(parentY) * parentPos(4);
    end
    position = [x0, y0, x1 - x0, y1 - y0];
end

function plot_ablation_summary(summaryTbl, colors, outDir)
    fig = figure('Name', 'Ablation summary', 'Units', 'centimeters', ...
        'Position', [2, 2, 17.2, 14.5]);
    tl = tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');
    methods = categorical({'Proposed','A1','A2','A3'}, {'Proposed','A1','A2','A3'}, 'Ordinal', true);
    values = {summaryTbl.MaxPPCViolation_m, summaryTbl.MinSafetyDistance_m, ...
        summaryTbl.PostSwitchControlRMS, 100*summaryTbl.SaturationRatio};
    titles = {'PPC constraint violation', 'Safety margin', ...
        'Post-switch control burden', 'Saturation activity'};
    ylabels = {'Max PPC violation (m)', 'Minimum distance (m)', ...
        'RMS normalized demand', 'Samples near saturation (\%)'};
    for k = 1:4
        ax = nexttile(tl, k); hold(ax, 'on'); grid(ax, 'on'); box(ax, 'on'); style_axes(ax);
        b = bar(ax, methods, values{k}, 'FaceColor', 'flat'); b.CData = colors;
        title(ax, titles{k}, 'FontWeight', 'normal'); ylabel(ax, ylabels{k});
        if k == 2
            yline(ax, 10, 'r--', 'LineWidth', 1.1);
        end
    end
    save_compare_fig(fig, outDir, 'FigC4_Ablation_Summary');
end

function plot_ablation_threepanel(data, colors, styles, outDir)
    fig = figure('Name', 'Ablation three-panel', 'Units', 'centimeters', ...
        'Position', [2, 2, 17.2, 17.5]);
    tl = tiledlayout(fig, 3, 1, 'Padding', 'compact', 'TileSpacing', 'compact');

    % A1: observer layer
    ax1 = nexttile(tl, 1); hold(ax1, 'on'); grid(ax1, 'on'); box(ax1, 'on');
    style_axes(ax1);
    win = data(1).t >= 0 & data(1).t <= 10;
    plot(ax1, data(1).t(win), data(1).obsMaxActive(win), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 2.2, ...
        'DisplayName', 'Proposed');
    plot(ax1, data(2).t(win), data(2).obsMaxActive(win), ...
        'Color', colors(2,:), 'LineStyle', styles{2}, 'LineWidth', 2.2, ...
        'DisplayName', 'A1 without restart gain');
    xline(ax1, 5, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 1.0, 'HandleVisibility', 'off');
    ylabel(ax1, 'Max observer error (m)');
    title(ax1, '(a) Observer layer: prescribed-time recovery window', ...
        'FontWeight', 'normal');
    legend(ax1, 'Location', 'northeast', 'Box', 'off');
    xlim(ax1, [0 10]);

    % A2: guidance layer
    ax2 = nexttile(tl, 2); hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on');
    style_axes(ax2);
    win = data(1).t >= 45 & data(1).t <= 80;
    plot(ax2, data(1).t(win), data(1).pairMinActive(win), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 2.2, ...
        'DisplayName', 'Proposed');
    plot(ax2, data(3).t(win), data(3).pairMinActive(win), ...
        'Color', colors(3,:), 'LineStyle', styles{3}, 'LineWidth', 2.2, ...
        'DisplayName', 'A2 fixed assignment');
    xline(ax2, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 1.0, 'HandleVisibility', 'off');
    yline(ax2, 10, 'r--', 'LineWidth', 1.1, 'HandleVisibility', 'off');
    ylabel(ax2, 'Minimum distance (m)');
    title(ax2, '(b) Guidance layer: label-free ordering preserves spacing', ...
        'FontWeight', 'normal');
    legend(ax2, 'Location', 'southeast', 'Box', 'off');
    xlim(ax2, [45 80]);
    ylim(ax2, [8 21]);

    % A3: tracking layer
    ax3 = nexttile(tl, 3); hold(ax3, 'on'); grid(ax3, 'on'); box(ax3, 'on');
    style_axes(ax3);
    plot(ax3, data(1).t(win), data(1).ppcVioMaxActive(win), ...
        'Color', colors(1,:), 'LineStyle', styles{1}, 'LineWidth', 2.2, ...
        'DisplayName', 'Proposed');
    plot(ax3, data(4).t(win), data(4).ppcVioMaxActive(win), ...
        'Color', colors(4,:), 'LineStyle', styles{4}, 'LineWidth', 2.4, ...
        'DisplayName', 'A3 rigid PPC');
    xline(ax3, data(1).switchTime, '-.', 'Color', [0.15 0.15 0.15], ...
        'LineWidth', 1.0, 'HandleVisibility', 'off');
    xlabel(ax3, 'Time (s)');
    ylabel(ax3, 'Max PPC violation (m)');
    title(ax3, '(c) Tracking layer: flexible PPC avoids rigid-bound infeasibility', ...
        'FontWeight', 'normal');
    legend(ax3, 'Location', 'southwest', 'Box', 'off');
    xlim(ax3, [45 80]);

    save_compare_fig(fig, outDir, 'FigC1_Ablation_ThreePanel');
end

function plot_overall_profile(summaryTbl, colors, outDir)
    fig = figure('Name', 'Overall ablation profile', 'Units', 'centimeters', ...
        'Position', [2, 2, 17.5, 10.5]);
    tl = tiledlayout(fig, 1, 2, 'Padding', 'compact', 'TileSpacing', 'compact');
    methods = {'Proposed','A1','A2','A3'};
    costNames = {'Obs. at 5s', 'Safety deficit', 'PPC vio.', 'Ctrl RMS'};
    safetyDeficit = max(0, 10 - summaryTbl.MinSafetyDistance_m);
    costRaw = [summaryTbl.ObserverErrorAtTa_m, ...
               safetyDeficit, ...
               summaryTbl.MaxPPCViolation_m, ...
               summaryTbl.PostSwitchControlRMS];
    normCost = costRaw ./ max(costRaw, [], 1);
    normCost(~isfinite(normCost)) = 0;

    ax1 = nexttile(tl, 1); hold(ax1, 'on'); box(ax1, 'on');
    imagesc(ax1, normCost);
    colormap(ax1, soft_cost_colormap());
    clim(ax1, [0 1]);
    axis(ax1, 'tight');
    ax1.YTick = 1:numel(methods);
    ax1.YTickLabel = methods;
    ax1.YDir = 'reverse';
    ax1.XTick = 1:numel(costNames);
    ax1.XTickLabel = costNames;
    ax1.XTickLabelRotation = 25;
    ax1.TickLength = [0 0];
    ax1.FontName = 'Times New Roman';
    ax1.FontSize = 10.5;
    title(ax1, '(a) Normalized performance cost', 'FontWeight', 'normal');
    for r = 1:size(normCost,1)
        for c = 1:size(normCost,2)
            if normCost(r,c) > 0.55
                txtColor = [1 1 1];
            else
                txtColor = [0.12 0.12 0.12];
            end
            text(ax1, c, r, sprintf('%.2f', normCost(r,c)), ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
                'FontName', 'Times New Roman', 'FontSize', 9.5, ...
                'Color', txtColor);
        end
    end

    ax2 = nexttile(tl, 2); hold(ax2, 'on'); grid(ax2, 'on'); box(ax2, 'on');
    style_axes(ax2);
    yyaxis(ax2, 'left');
    methodCats = categorical(methods, methods, 'Ordinal', true);
    b = bar(ax2, methodCats, summaryTbl.MinSafetyDistance_m, ...
        'FaceColor', 'flat');
    b.CData = colors;
    yline(ax2, 10, '--', 'Color', [0.80 0.10 0.10], 'LineWidth', 1.2);
    ylabel(ax2, 'Minimum distance (m)');
    ylim(ax2, [8 18]);
    ax2.YColor = [0.05 0.05 0.05];

    yyaxis(ax2, 'right');
    plot(ax2, methodCats, 100 * summaryTbl.SaturationRatio, ...
        'o-', 'Color', [0.20 0.20 0.20], 'MarkerFaceColor', [0.20 0.20 0.20], ...
        'LineWidth', 1.5, 'MarkerSize', 5);
    ylabel(ax2, 'Near-saturation samples (\%)');
    ylim(ax2, [0 65]);
    ax2.YColor = [0.20 0.20 0.20];
    title(ax2, '(b) Safety margin and saturation activity', 'FontWeight', 'normal');
    xlabel(ax2, 'Method');

    save_compare_fig(fig, outDir, 'FigC2_Overall_Profile');
end

function cmap = soft_cost_colormap()
    base = [0.965 0.975 0.985;
            0.785 0.870 0.930;
            0.420 0.640 0.820;
            0.125 0.330 0.580];
    x = linspace(0, 1, size(base,1));
    xi = linspace(0, 1, 256);
    cmap = interp1(x, base, xi);
end

function lim = local_ppc_ylim(lower, upper, proposed, a3)
    vals = [lower(:); upper(:); proposed(:); a3(:)];
    vals = vals(isfinite(vals));
    if isempty(vals)
        lim = [-1 1];
        return;
    end
    lo = min(vals);
    hi = max(vals);
    pad = 0.10 * max(1, hi - lo);
    lim = [lo - pad, hi + pad];
end

function ticks = sparse_ticks(lim, maxTicks)
    if nargin < 2
        maxTicks = 3;
    end
    lim = sort(lim(:).');
    span = diff(lim);
    if ~isfinite(span) || span <= 0
        ticks = lim(1);
        return;
    end

    exponent = floor(log10(span)) - 2;
    candidates = [];
    for e = exponent:(exponent + 6)
        candidates = [candidates, [1 2 5] * 10^e]; %#ok<AGROW>
    end
    candidates = unique(candidates(candidates > 0));

    bestTicks = [];
    for step = candidates
        firstTick = ceil(lim(1) / step) * step;
        lastTick = floor(lim(2) / step) * step;
        ticksNow = firstTick:step:lastTick;
        ticksNow = ticksNow(ticksNow >= lim(1) - eps & ticksNow <= lim(2) + eps);
        if numel(ticksNow) >= 2 && numel(ticksNow) <= maxTicks
            bestTicks = ticksNow;
            break;
        end
    end

    if isempty(bestTicks)
        ticks = linspace(lim(1), lim(2), min(2, maxTicks));
    else
        ticks = bestTicks;
    end
end

function y = mask_inactive(y, valid)
    y = y(:);
    valid = valid(:);
    y(~valid) = NaN;
end

function fill_valid_envelope(ax, t, lower, upper, color)
    valid = isfinite(t) & isfinite(lower) & isfinite(upper);
    if ~any(valid)
        return;
    end
    d = diff([false; valid(:); false]);
    starts = find(d == 1);
    stops = find(d == -1) - 1;
    for k = 1:numel(starts)
        idx = starts(k):stops(k);
        hv = 'off';
        if k == 1
            hv = 'on';
        end
        fill(ax, [t(idx); flipud(t(idx))], [upper(idx); flipud(lower(idx))], color, ...
            'EdgeColor', 'none', 'FaceAlpha', 0.30, ...
            'DisplayName', 'Flexible PPC envelope', 'HandleVisibility', hv);
    end
end

%% ========================= extraction =========================
function c = load_ablation_case(modelName, label)
    resFile = fullfile('sim_results', [modelName, '_res.mat']);
    if ~exist(resFile, 'file')
        error('Result file not found: %s', resFile);
    end

    S = load(resFile);
    D = get_main_container(S);
    tout = get_numeric_signal(D, 'tout');
    if isempty(tout)
        tout = get_signal(D, 'agent1').time;
    end
    tout = tout(:);

    metrics = load_metrics(modelName);
    if isfield(metrics, 'switch_time')
        switchTime = metrics.switch_time;
    else
        switchTime = 50;
    end
    if isfield(metrics, 'active_flags')
        activeAfter = logical(metrics.active_flags(:).');
    else
        activeAfter = [true true true true false false];
    end
    if isfield(metrics, 'tau_u_limit')
        tauULim = metrics.tau_u_limit;
    else
        tauULim = 800;
    end
    if isfield(metrics, 'tau_r_limit')
        tauRLim = metrics.tau_r_limit;
    else
        tauRLim = 400;
    end

    numPts = 8000;
    numAgents = 6;
    t = linspace(tout(1), tout(end), numPts).';
    activeMask = true(numPts, numAgents);
    activeMask(t >= switchTime, ~activeAfter) = false;
    activeCount = sum(activeMask, 2);

    p0 = interp_vec2(D, 'p0', tout, t);
    pAgent = nan(numPts, 2, numAgents);
    pHat = nan(numPts, 2, numAgents);
    pDes = nan(numPts, 2, numAgents);
    rho = nan(numPts, numAgents);
    bounds = nan(numPts, 2, numAgents);
    tauU = nan(numPts, numAgents);
    tauR = nan(numPts, numAgents);

    for i = 1:numAgents
        pAgent(:,:,i) = interp_vec2(D, sprintf('agent%d', i), tout, t);
        pHat(:,:,i) = interp_vec2(D, sprintf('p_hat_%d', i), tout, t);
        pDes(:,:,i) = interp_vec2(D, sprintf('p_d_%d', i), tout, t);
        rho(:,i) = interp_scalar(D, sprintf('rho_e%d', i), tout, t);
        bounds(:,:,i) = interp_vec2(D, sprintf('B_rho%d', i), tout, t);
        tauU(:,i) = interp_scalar(D, sprintf('t_u%d', i), tout, t);
        tauR(:,i) = interp_scalar(D, sprintf('t_r%d', i), tout, t);
    end

    obsErr = nan(numPts, numAgents);
    formErr = nan(numPts, numAgents);
    ppcVio = nan(numPts, numAgents);
    normDemand = nan(numPts, numAgents);
    for i = 1:numAgents
        obsErr(:,i) = vecnorm(pHat(:,:,i) - p0, 2, 2);
        formErr(:,i) = vecnorm(pAgent(:,:,i) - pDes(:,:,i), 2, 2);
        lower = bounds(:,1,i);
        upper = bounds(:,2,i);
        ppcVio(:,i) = max([rho(:,i) - upper, lower - rho(:,i), zeros(numPts,1)], [], 2);
        normDemand(:,i) = max(abs(tauU(:,i)) ./ tauULim, abs(tauR(:,i)) ./ tauRLim);
    end
    obsErr(~activeMask) = NaN;
    formErr(~activeMask) = NaN;
    ppcVio(~activeMask) = NaN;
    normDemand(~activeMask) = NaN;

    c.modelName = modelName;
    c.label = label;
    c.t = t;
    c.switchTime = switchTime;
    c.activeAfter = activeAfter;
    c.activeMask = activeMask;
    c.activeCount = activeCount;
    c.tauULim = tauULim;
    c.tauRLim = tauRLim;
    c.p0 = p0;
    c.pAgent = pAgent;
    c.pHat = pHat;
    c.pDes = pDes;
    c.rho = rho;
    c.bounds = bounds;
    c.tauU = tauU;
    c.tauR = tauR;
    c.obsMaxActive = max(obsErr, [], 2, 'omitnan');
    c.obsMeanActive = mean(obsErr, 2, 'omitnan');
    c.formMaxActive = max(formErr, [], 2, 'omitnan');
    c.formMeanActive = mean(formErr, 2, 'omitnan');
    c.ppcVioMaxActive = max(ppcVio, [], 2, 'omitnan');
    c.normDemandMaxActive = max(normDemand, [], 2, 'omitnan');
    c.normDemandRMSActive = sqrt(mean(normDemand.^2, 2, 'omitnan'));
    c.pairMinActive = compute_min_pair_distance(pAgent, activeMask);
    c.pairSpreadActive = compute_pair_spread(pAgent, activeMask);
end

function metrics = load_metrics(modelName)
    metrics = struct();
    f = fullfile('sim_results', [modelName, '_paper_metrics.mat']);
    if exist(f, 'file')
        S = load(f);
        if isfield(S, 'paper_metrics')
            metrics = S.paper_metrics;
        end
    end
end

function summaryTbl = build_summary_table(data)
    n = numel(data);
    method = strings(n,1);
    maxPPC = nan(n,1);
    minDist = nan(n,1);
    postRMS = nan(n,1);
    satRatio = nan(n,1);
    obsAtTa = nan(n,1);
    obsPeakAfterSwitch = nan(n,1);
    formMeanAfterSwitch = nan(n,1);

    for k = 1:n
        d = data(k);
        method(k) = string(d.label);
        post = d.t >= d.switchTime;
        maxPPC(k) = max(d.ppcVioMaxActive, [], 'omitnan');
        minDist(k) = min(d.pairMinActive, [], 'omitnan');
        postRMS(k) = mean(d.normDemandRMSActive(post), 'omitnan');
        satRatio(k) = mean(d.normDemandMaxActive(post) >= 0.98, 'omitnan');
        [~, iTa] = min(abs(d.t - 5));
        obsAtTa(k) = d.obsMaxActive(iTa);
        obsPeakAfterSwitch(k) = max(d.obsMaxActive(post), [], 'omitnan');
        formMeanAfterSwitch(k) = mean(d.formMeanActive(post), 'omitnan');
    end

    summaryTbl = table(method, maxPPC, minDist, postRMS, satRatio, ...
        obsAtTa, obsPeakAfterSwitch, formMeanAfterSwitch, ...
        'VariableNames', {'Method', 'MaxPPCViolation_m', ...
        'MinSafetyDistance_m', 'PostSwitchControlRMS', 'SaturationRatio', ...
        'ObserverErrorAtTa_m', 'PostSwitchPeakObserverError_m', ...
        'PostSwitchMeanFormationError_m'});
end

function y = compute_min_pair_distance(pAgent, activeMask)
    numPts = size(pAgent, 1);
    y = nan(numPts, 1);
    for k = 1:numPts
        idx = find(activeMask(k,:));
        vals = [];
        for a = 1:numel(idx)
            for b = a+1:numel(idx)
                i = idx(a); j = idx(b);
                vals(end+1,1) = norm(pAgent(k,:,i) - pAgent(k,:,j)); %#ok<AGROW>
            end
        end
        if ~isempty(vals)
            y(k) = min(vals);
        end
    end
end

function y = compute_pair_spread(pAgent, activeMask)
    numPts = size(pAgent, 1);
    y = nan(numPts, 1);
    for k = 1:numPts
        idx = find(activeMask(k,:));
        vals = [];
        for a = 1:numel(idx)
            for b = a+1:numel(idx)
                i = idx(a); j = idx(b);
                vals(end+1,1) = norm(pAgent(k,:,i) - pAgent(k,:,j)); %#ok<AGROW>
            end
        end
        if ~isempty(vals)
            y(k) = max(vals) - min(vals);
        end
    end
end

%% ========================= signal helpers =========================
function y = interp_vec2(D, name, tout, tRef)
    sig = get_signal(D, name);
    [t, raw] = read_vec2(sig, tout);
    y = interp1(t, raw, tRef, 'linear', 'extrap');
end

function y = interp_scalar(D, name, tout, tRef)
    sig = get_signal(D, name);
    [t, raw] = read_scalar(sig, tout);
    y = interp1(t, raw, tRef, 'linear', 'extrap');
end

function D = get_main_container(S)
    if isfield(S, 'out')
        D = S.out;
    else
        D = S;
    end
end

function val = get_numeric_signal(D, name)
    val = [];
    if isstruct(D) && isfield(D, name)
        val = D.(name);
        return;
    end
    try
        val = D.get(name);
        if ~isempty(val)
            return;
        end
    catch
    end
    try
        val = D.(name);
    catch
    end
end

function sig = get_signal(D, name)
    sig = [];
    if isstruct(D) && isfield(D, name)
        sig = D.(name);
        return;
    end
    try
        sig = D.get(name);
        if ~isempty(sig)
            return;
        end
    catch
    end
    try
        sig = D.(name);
    catch
    end
    if isempty(sig)
        error('Signal not found: %s', name);
    end
end

function [t, y] = read_scalar(sig, tout)
    if isstruct(sig)
        if isfield(sig, 'time') && ~isempty(sig.time)
            t = sig.time(:);
        else
            t = tout(:);
        end
        y = squeeze(sig.signals.values);
        y = y(:);
        return;
    end
    try
        t = sig.Time(:);
        y = squeeze(sig.Data);
        y = y(:);
        return;
    catch
    end
    error('Unsupported scalar signal format.');
end

function [t, y] = read_vec2(sig, tout)
    if isstruct(sig)
        if isfield(sig, 'time') && ~isempty(sig.time)
            t = sig.time(:);
        else
            t = tout(:);
        end
        y = force_to_Nx2(sig.signals.values);
        if size(y,1) ~= numel(t) && numel(t) == numel(tout)
            t = linspace(tout(1), tout(end), size(y,1)).';
        end
        return;
    end
    try
        t = sig.Time(:);
        y = force_to_Nx2(sig.Data);
        return;
    catch
    end
    error('Unsupported vector signal format.');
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
    elseif ndims(v) == 3 && sz(2) == 1 && sz(3) >= 2
        y = squeeze(v(:,1,1:2));
    else
        error('Unrecognized vector signal shape: [%s]', num2str(sz));
    end
end

%% ========================= style =========================
function save_compare_fig(fig, outDir, baseName)
    exportgraphics(fig, fullfile(outDir, [baseName, '.eps']), 'ContentType', 'vector');
    exportgraphics(fig, fullfile(outDir, [baseName, '.jpg']), 'Resolution', 600);
    exportgraphics(fig, fullfile(outDir, [baseName, '.pdf']), 'ContentType', 'vector');
end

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
        'FontSize', 10.5, ...
        'FontName', 'Times New Roman');
    ax.GridAlpha = 0.13;
end

function style_small_axes(ax)
    ax.LineWidth = 0.55;
    ax.GridAlpha = 0.12;
end
