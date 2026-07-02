function savere_join_paper(baseModelName, caseName)
%SAVERE_JOIN_PAPER Run the join-case simulation without overwriting M1 data.
%
%   savere_join_paper()
%   savere_join_paper('abl_M1_join5_model', 'abl_M1_join5')

    if nargin < 1 || isempty(baseModelName)
        baseModelName = 'abl_M1_join5_model';
    end
    if nargin < 2 || isempty(caseName)
        caseName = 'abl_M1_join5';
    end
    baseModelName = char(baseModelName);
    caseName = char(caseName);

    fprintf('### Join-case simulation started: %s -> %s ###\n', baseModelName, caseName);
    ensure_join_model(baseModelName);

    if exist('ini_join_paper.m', 'file')
        fprintf('-> Running ini_join_paper.m...\n');
        evalin('base', 'run(''ini_join_paper.m'')');
    else
        error('ini_join_paper.m not found.');
    end

    try
        load_system(baseModelName);
        set_param(baseModelName, 'SimulationMode', 'normal');
        out = sim(baseModelName, 'ReturnWorkspaceOutputs', 'on');
        close_system(baseModelName, 0);
    catch ME
        fprintf('Simulation failed:\n%s\n', ME.message);
        if bdIsLoaded(baseModelName), close_system(baseModelName, 0); end
        rethrow(ME);
    end

    resDir = 'sim_results';
    if ~exist(resDir, 'dir'), mkdir(resDir); end
    savePath = fullfile(resDir, [caseName, '_res.mat']);

    A_raw1 = evalin('base', 'A_raw1');
    A_raw2 = evalin('base', 'A_raw2');
    beta1 = evalin('base', 'beta1');
    beta2 = evalin('base', 'beta2');

    provenance = struct();
    provenance.modelName = baseModelName;
    provenance.caseName = caseName;
    provenance.createdBy = 'savere_join_paper.m';
    provenance.initialization = 'ini_join_paper.m';
    provenance.switch_time = 50;
    provenance.active_before = active_from_graph(A_raw1, beta1);
    provenance.active_after = active_from_graph(A_raw2, beta2);
    provenance.tau_limits = detect_tau_limits(baseModelName);
    provenance.notes = { ...
        'Join scenario using a proposed-M1 model copy with a pre-join staging branch for USV_new, stored internally in channel 5.', ...
        'USV_new is isolated before t = 50 s, follows a target-relative staging offset, and joins the active communication graph at t = 50 s.', ...
        'USV6 remains inactive and is omitted from the join-case plots.', ...
        'The result is saved under a separate case name to avoid overwriting the removal scenario.'};

    save(savePath, 'out', 'A_raw1', 'A_raw2', 'beta1', 'beta2', 'provenance', '-v7.3');
    fprintf('-> Saved result: %s\n', savePath);

    fprintf('-> Generating join-case figures...\n');
    plot_join_publication_refined(caseName);
    fprintf('### Join-case simulation completed ###\n');
end

function ensure_join_model(modelName)
    if ~strcmp(modelName, 'abl_M1_join5_model')
        return;
    end

    sourceModel = 'abl_M1_proposed';
    if ~exist([modelName, '.slx'], 'file')
        fprintf('-> Creating join model copy from %s.slx...\n', sourceModel);
        load_system(sourceModel);
        save_system(sourceModel, modelName);
        close_system(sourceModel, 0);
    end

    load_system(modelName);
    rt = sfroot;
    charts = rt.find('-isa', 'Stateflow.EMChart');
    patched = 0;
    for k = 1:numel(charts)
        script = charts(k).Script;
        if contains(script, 'function [dp_hat_i, dv_hat_i, dp_d_i] = Follower_Model') && ...
                contains(script, 'p_d_i = p_d_all(2*(id-1)+1:2*id);')
            if ~contains(script, 'JOIN_CASE_STAGING')
                marker = '    p_d_i = p_d_all(2*(id-1)+1:2*id);';
                insertion = sprintf([ ...
                    '%s\n\n', ...
                    '    %% JOIN_CASE_STAGING: before joining, USV_new waits at a moving target-relative offset in channel 5.\n', ...
                    '    if id == 5 && all(A_row(id,:) == 0) && beta(id) == 0\n', ...
                    '        join_offset = [20; -18];\n', ...
                    '        target_acc = [0.08*sin(0.05*t); 0.08*cos(0.05*t)];\n', ...
                    '        dp_hat_i = v0;\n', ...
                    '        dv_hat_i = target_acc;\n', ...
                    '        p_d_ref = p0 + join_offset;\n', ...
                    '        dp_d_i = v0 - 0.25*(p_d_i - p_d_ref);\n', ...
                    '        return;\n', ...
                    '    end'], marker);
                charts(k).Script = strrep(script, marker, insertion);
                patched = patched + 1;
            end
        end
    end
    save_system(modelName);
    close_system(modelName, 0);
    if patched > 0
        fprintf('-> Patched %d follower charts for join staging.\n', patched);
    else
        fprintf('-> Join model staging branch already present.\n');
    end
end

function active = active_from_graph(A, beta)
    active = (sum(abs(A), 1).' + sum(abs(A), 2) + abs(beta(:))) > 0;
end

function tau_limits = detect_tau_limits(modelName)
    tau_limits = struct('u', 1000, 'r', 500);
    try
        load_system(modelName);
        rt = sfroot;
        charts = rt.find('-isa', 'Stateflow.EMChart');
        paths = arrayfun(@(c)c.Path, charts, 'UniformOutput', false);
        idx = find(endsWith(paths, '/Controler1'), 1);
        if ~isempty(idx)
            script = charts(idx).Script;
            u_match = regexp(script, 'tau_bu_rho\s*=\s*([0-9.]+)', 'tokens', 'once');
            r_match = regexp(script, 'tau_bu_psi\s*=\s*([0-9.]+)', 'tokens', 'once');
            if ~isempty(u_match), tau_limits.u = str2double(u_match{1}); end
            if ~isempty(r_match), tau_limits.r = str2double(r_match{1}); end
        end
        close_system(modelName, 0);
    catch
        if bdIsLoaded(modelName), close_system(modelName, 0); end
    end
end
