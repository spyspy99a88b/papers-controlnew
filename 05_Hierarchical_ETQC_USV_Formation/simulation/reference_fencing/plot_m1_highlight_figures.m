function plot_m1_highlight_figures(modelName)
%PLOT_M1_HIGHLIGHT_FIGURES Generate the spatiotemporal and topology highlights.

    if nargin < 1 || isempty(modelName)
        modelName = 'abl_M1_proposed';
    end

    set(groot, 'defaultFigureVisible', 'off');
    set(groot, 'defaultAxesFontName', 'Times New Roman');
    set(groot, 'defaultTextFontName', 'Times New Roman');
    set(groot, 'defaultTextInterpreter', 'latex');
    set(groot, 'defaultAxesTickLabelInterpreter', 'latex');
    set(groot, 'defaultLegendInterpreter', 'latex');

    outDir = fullfile('figures_OE', [modelName, '_highlight']);
    if ~exist(outDir, 'dir'), mkdir(outDir); end

    d = load_highlight_data(modelName);
    C = highlight_usv_colors();
    plot_spatiotemporal_trajectory(d, C, outDir);
    plot_topology_movie_frames(d, C, outDir);
    fprintf('Highlight figures generated in %s\n', outDir);
end

function plot_spatiotemporal_trajectory(d, C, outDir)
    fig = figure('Name', 'Spatiotemporal fencing trajectory', ...
        'Units', 'centimeters', 'Position', [2 2 17.5 14.5], 'Color', 'w');
    ax = axes(fig); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
    style_axes(ax);

    timeMap = highlight_time_colormap(256);
    oceanHandle = draw_ocean_floor(ax, d);
    theta = linspace(0, 2*pi, 64).';
    tubeIdx = 1:30:numel(d.t);
    X = d.p0(tubeIdx,1).' + d.radius*cos(theta);
    Y = d.p0(tubeIdx,2).' + d.radius*sin(theta);
    Z = repmat(d.t(tubeIdx).', numel(theta), 1);
    surf(ax, X, Y, Z, Z, 'FaceAlpha', 0.08, 'EdgeAlpha', 0.025, ...
        'FaceColor', 'interp', 'HandleVisibility', 'off');
    colormap(ax, timeMap);

    plot3(ax, d.p0(:,1), d.p0(:,2), d.t, 'k--', 'LineWidth', 1.9, ...
        'DisplayName', 'Target path');
    h = gobjects(6,1);
    for i = 1:6
        valid = d.validMask(:,i);
        if i <= 4
            lineWidth = 1.60;
        else
            lineWidth = 1.15;
        end
        h(i) = plot3(ax, d.pAgent(valid,1,i), d.pAgent(valid,2,i), d.t(valid), ...
            '-', 'Color', C(i,:), 'LineWidth', lineWidth, ...
            'DisplayName', sprintf('USV%d', i));
    end

    polygonTimes = [0 15 30 45 60 75];
    for s = 1:numel(polygonTimes)
        ts = polygonTimes(s);
        [~, k] = min(abs(d.t-ts));
        active = find(d.validMask(k,:));
        xSnap = reshape(d.pAgent(k,1,active), [], 1);
        ySnap = reshape(d.pAgent(k,2,active), [], 1);
        angle = atan2(ySnap-d.p0(k,2), xSnap-d.p0(k,1));
        [~, order] = sort(angle);
        xPoly = [xSnap(order); xSnap(order(1))];
        yPoly = [ySnap(order); ySnap(order(1))];
        zPoly = repmat(d.t(k), numel(xPoly), 1);
        timeColor = interp1(linspace(d.t(1),d.t(end),256), timeMap, d.t(k));
        patch(ax, xPoly, yPoly, zPoly, timeColor, 'FaceAlpha', 0.09, ...
            'EdgeColor', timeColor, 'LineWidth', 0.95, 'HandleVisibility', 'off');
        scatter3(ax, xSnap, ySnap, repmat(d.t(k),numel(active),1), ...
            26, repmat(timeColor,numel(active),1), 'filled', ...
            'MarkerEdgeColor', 'none', 'HandleVisibility', 'off');
    end
    xlabel(ax, '$x$ (m)'); ylabel(ax, '$y$ (m)'); zlabel(ax, 'Time (s)');
    view(ax, 42, 26); axis(ax, 'tight');
    uistack(oceanHandle, 'bottom');
    ax.GridAlpha = 0.18;
    legend(ax, [h; findobj(ax,'DisplayName','Target path')], ...
        'Location', 'northeast', 'NumColumns', 2, ...
        'Box', 'off', 'FontSize', 8.2);
    cb = colorbar(ax, 'eastoutside');
    cb.Label.String = 'Snapshot time (s)';
    clim(ax, [d.t(1) d.t(end)]);
    save_figure(fig, outDir, 'FigH1_Spatiotemporal_Trajectory');
end

function oceanHandle = draw_ocean_floor(ax, d)
    xAll = [d.p0(:,1); reshape(d.pAgent(:,1,:), [], 1)];
    yAll = [d.p0(:,2); reshape(d.pAgent(:,2,:), [], 1)];
    xAll = xAll(isfinite(xAll));
    yAll = yAll(isfinite(yAll));
    padX = 18;
    padY = 16;
    xLim = [min(xAll)-padX, max(xAll)+48];
    yLim = [min(yAll)-padY, max(yAll)+padY];

    nx = 120;
    ny = 96;
    [Xw, Yw] = meshgrid(linspace(xLim(1), xLim(2), nx), ...
                        linspace(yLim(1), yLim(2), ny));
    wave = 0.5 + 0.5*sin(0.075*Xw + 0.11*Yw) .* cos(0.055*Xw - 0.095*Yw);
    ripple = 0.5 + 0.5*sin(0.18*Xw - 0.04*Yw);
    texture = 0.72*wave + 0.28*ripple;
    shallow = reshape([0.78 0.93 0.98], 1, 1, 3);
    deep = reshape([0.42 0.76 0.88], 1, 1, 3);
    Cw = shallow.*(1-texture) + deep.*texture;
    Zw = zeros(size(Xw));
    oceanHandle = surf(ax, Xw, Yw, Zw, Cw, ...
        'FaceColor', 'texturemap', 'EdgeColor', 'none', ...
        'FaceAlpha', 0.58, 'AmbientStrength', 0.65, ...
        'DiffuseStrength', 0.35, 'HandleVisibility', 'off');

    waveColor = [0.72 0.93 0.99];
    for yy = linspace(yLim(1)+5, yLim(2)-5, 10)
        xx = linspace(xLim(1), xLim(2), 260);
        yyLine = yy + 1.0*sin(0.055*xx + 0.12*yy);
        plot3(ax, xx, yyLine, 0.12*ones(size(xx)), '-', ...
            'Color', [waveColor 0.22], 'LineWidth', 0.55, ...
            'HandleVisibility', 'off');
    end
end

function plot_topology_movie_frames(d, C, outDir)
    A1 = [0 1 1 0 1 1; 1 0 1 1 0 1; 1 1 0 1 0 0; ...
          0 1 1 0 1 0; 1 0 0 1 0 1; 1 1 0 0 1 0];
    A2 = [0 1 0 1 0 0; 1 0 1 1 0 0; 0 1 0 1 0 0; ...
          1 1 1 0 0 0; 0 0 0 0 0 0; 0 0 0 0 0 0];
    beta1 = [0 1 0 0 1 1];
    beta2 = [0 1 1 0 0 0];
    frameTimes = [45 50 55 70];
    frameLabels = {'(a)', '(b)', '(c)', '(d)'};

    fig = figure('Name', 'Topology reconstruction frames', ...
        'Units', 'centimeters', 'Position', [2 2 18.2 14.5], 'Color', 'w');
    tl = tiledlayout(fig, 2, 2, 'Padding', 'compact', 'TileSpacing', 'compact');

    for f = 1:4
        ax = nexttile(tl, f); hold(ax, 'on'); box(ax, 'on'); grid(ax, 'on');
        style_axes(ax); axis(ax, 'equal');
        [~, k] = min(abs(d.t-frameTimes(f)));
        rel = squeeze(d.pAgent(k,:,:)).' - d.p0(k,:);
        relDes = squeeze(d.pDes(k,:,:)).' - d.p0(k,:);

        if frameTimes(f) < d.switchTime
            A = A1; beta = beta1; active = 1:6; removed = [];
        else
            A = A2; beta = beta2; active = find(d.activeAfter); removed = find(~d.activeAfter);
        end

        ang = linspace(0,2*pi,240);
        plot(ax, d.radius*cos(ang), d.radius*sin(ang), '--', ...
            'Color', [0.50 0.54 0.59], 'LineWidth', 0.9, 'HandleVisibility', 'off');

        for i = 1:6
            for j = i+1:6
                if A(i,j) > 0
                    plot(ax, rel([i j],1), rel([i j],2), '-', ...
                        'Color', [0.48 0.55 0.62], 'LineWidth', 1.05, ...
                        'HandleVisibility', 'off');
                end
            end
        end
        for i = active
            if beta(i) > 0
                plot(ax, [0 rel(i,1)], [0 rel(i,2)], '--', ...
                    'Color', [0.78 0.24 0.18], 'LineWidth', 1.05, ...
                    'HandleVisibility', 'off');
            end
            plot(ax, [rel(i,1) relDes(i,1)], [rel(i,2) relDes(i,2)], ':', ...
                'Color', [C(i,:) 0.45], 'LineWidth', 0.8, 'HandleVisibility', 'off');
            plot(ax, relDes(i,1), relDes(i,2), 'o', 'Color', C(i,:), ...
                'MarkerSize', 7, 'LineWidth', 1.2, 'HandleVisibility', 'off');
            scatter(ax, rel(i,1), rel(i,2), 48, C(i,:), 'filled', ...
                'MarkerEdgeColor', 'w', 'LineWidth', 0.7, 'HandleVisibility', 'off');
            text(ax, rel(i,1)+0.8, rel(i,2)+0.8, sprintf('%d',i), ...
                'FontSize', 8.5, 'Color', C(i,:));
        end

        if f == 2
            for i = removed
                plot(ax, rel(i,1), rel(i,2), 'x', 'Color', [0.25 0.25 0.25], ...
                    'MarkerSize', 10, 'LineWidth', 2.0, 'HandleVisibility', 'off');
            end
        end

        plot(ax, 0, 0, 'p', 'MarkerSize', 12, 'MarkerFaceColor', [0.10 0.10 0.10], ...
            'MarkerEdgeColor', 'w', 'LineWidth', 0.7, 'HandleVisibility', 'off');
        xlim(ax, [-22 22]); ylim(ax, [-22 22]);
        xlabel(ax, '$x_i-x_0$ (m)'); ylabel(ax, '$y_i-y_0$ (m)');
        text(ax, -20.2, 20.2, frameLabels{f}, ...
            'FontSize', 8.8, 'FontWeight', 'normal', ...
            'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
            'BackgroundColor', [1 1 1], 'Margin', 0.4, ...
            'HandleVisibility', 'off');
    end

    ax = nexttile(tl, 1);
    h1 = scatter(ax, nan, nan, 45, [0.05 0.36 0.63], 'filled', 'DisplayName', 'Actual USV');
    h2 = plot(ax, nan, nan, 'o', 'Color', [0.05 0.36 0.63], 'DisplayName', 'Desired slot');
    h3 = plot(ax, nan, nan, '-', 'Color', [0.48 0.55 0.62], 'DisplayName', 'Communication link');
    h4 = plot(ax, nan, nan, '--', 'Color', [0.78 0.24 0.18], 'DisplayName', 'Target-pinned link');
    h5 = plot(ax, nan, nan, 'p', 'MarkerFaceColor', [0.10 0.10 0.10], ...
        'MarkerEdgeColor', 'w', 'DisplayName', 'Target');
    lgd = legend(ax, [h1 h2 h3 h4 h5], 'Orientation', 'horizontal', ...
        'NumColumns', 5, 'Box', 'off', 'FontSize', 8.5);
    lgd.Layout.Tile = 'south';
    save_figure(fig, outDir, 'FigH2_Topology_Reconstruction_Frames');
end

function d = load_highlight_data(modelName)
    S = load(fullfile('sim_results', [modelName '_res.mat']));
    M = load(fullfile('sim_results', [modelName '_paper_metrics.mat']));
    D = S.out; metrics = M.paper_metrics;
    tRaw = D.agent1.time(:);
    t = linspace(tRaw(1), tRaw(end), 3500).';
    p0 = interp_vec2(D.p0, tRaw, t);
    pAgent = nan(numel(t),2,6);
    pDes = nan(numel(t),2,6);
    for i = 1:6
        pAgent(:,:,i) = interp_vec2(D.(sprintf('agent%d',i)), tRaw, t);
        pDes(:,:,i) = interp_vec2(D.(sprintf('p_d_%d',i)), tRaw, t);
    end
    activeAfter = logical(metrics.active_flags(:).');
    validMask = true(numel(t),6);
    validMask(t >= metrics.switch_time, ~activeAfter) = false;
    d.t = t; d.p0 = p0; d.pAgent = pAgent; d.pDes = pDes;
    d.activeAfter = activeAfter; d.validMask = validMask;
    d.switchTime = metrics.switch_time; d.radius = 10;
end

function y = interp_vec2(sig, tRaw, tRef)
    if isfield(sig,'time') && ~isempty(sig.time), t = sig.time(:); else, t = tRaw; end
    v = sig.signals.values; sz = size(v);
    if ismatrix(v) && sz(2) >= 2
        raw = v(:,1:2);
    elseif ndims(v) == 3 && sz(1) >= 2
        raw = squeeze(v(1:2,1,:)).';
    elseif ndims(v) == 3 && sz(2) >= 2
        raw = squeeze(v(1,1:2,:)).';
    else
        error('Unsupported signal shape [%s].', num2str(sz));
    end
    if numel(t) ~= size(raw,1)
        t = linspace(tRaw(1),tRaw(end),size(raw,1)).';
    end
    y = interp1(t,raw,tRef,'linear','extrap');
end

function style_axes(ax)
    set(ax, 'TickDir','in', 'LineWidth',0.70, 'FontSize',9.5, ...
        'XMinorTick','off', 'YMinorTick','off', ...
        'MinorGridLineStyle','none');
    ax.GridAlpha = 0.16;
end

function C = highlight_usv_colors()
    C = [0.020 0.300 0.530;  % USV1: deep maritime blue
         0.760 0.280 0.145;  % USV2: restrained vermilion
         0.895 0.580 0.075;  % USV3: warm amber
         0.395 0.220 0.560;  % USV4: muted violet
         0.340 0.530 0.390;  % USV5: sage green
         0.230 0.570 0.690]; % USV6: steel cyan
end

function cmap = highlight_time_colormap(n)
    anchors = [0.220 0.175 0.420;
               0.060 0.330 0.585;
               0.045 0.545 0.610;
               0.365 0.680 0.455;
               0.895 0.650 0.145];
    cmap = interp1(linspace(0,1,size(anchors,1)), anchors, ...
        linspace(0,1,n), 'linear');
end

function compose_h123_highlight_figure(outDir)
    h1Path = fullfile(outDir, 'FigH1_Spatiotemporal_Trajectory.jpg');
    h2Path = fullfile(outDir, 'FigH2_Topology_Reconstruction_Frames.jpg');
    h3Path = fullfile('figures_OE', 'Comparison_Ablation', ...
        'FigC3_RigidPPC_Proposed_vs_A3.jpg');
    if ~exist(h1Path, 'file') || ~exist(h2Path, 'file') || ~exist(h3Path, 'file')
        warning('Cannot compose H1-H3 figure because one or more source images are missing.');
        return;
    end

    I1 = imread(h1Path);
    I2 = imread(h2Path);
    I3 = imread(h3Path);
    figW = 18.2;
    margin = 0.28;
    gap = 0.28;
    topW = (figW - 2*margin - gap) / 2;
    bottomW = figW - 2*margin;
    h1 = topW * size(I1,1) / size(I1,2);
    h2 = topW * size(I2,1) / size(I2,2);
    topH = max(h1, h2);
    h3 = bottomW * size(I3,1) / size(I3,2);
    figH = margin + topH + gap + h3 + margin;

    fig = figure('Name', 'Combined H1-H2-H3 highlights', ...
        'Units', 'centimeters', 'Position', [2 2 figW figH], 'Color', 'w');
    yBottom = margin;
    yTop = margin + h3 + gap;
    show_image_axes(fig, I1, [margin, yTop + (topH-h1)/2, topW, h1]);
    show_image_axes(fig, I2, [margin + topW + gap, yTop + (topH-h2)/2, topW, h2]);
    show_image_axes(fig, I3, [margin, yBottom, bottomW, h3]);

    save_figure(fig, outDir, 'FigH123_Combined_Highlights');
end

function show_image_axes(fig, img, pos)
    ax = axes(fig, 'Units', 'centimeters', 'Position', pos);
    image(ax, img);
    axis(ax, 'image');
    axis(ax, 'off');
end

function save_figure(fig, outDir, baseName)
    exportgraphics(fig, fullfile(outDir,[baseName '.eps']), 'ContentType','vector');
    exportgraphics(fig, fullfile(outDir,[baseName '.jpg']), 'Resolution',600);
    exportgraphics(fig, fullfile(outDir,[baseName '.pdf']), ...
        'ContentType','image', 'Resolution',600);
end
