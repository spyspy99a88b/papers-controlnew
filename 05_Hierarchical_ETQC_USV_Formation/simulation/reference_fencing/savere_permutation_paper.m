function savere_permutation_paper(baseModelName, caseName, permOldFromNew)
%SAVERE_PERMUTATION_PAPER Run a relabeling test without overwriting M1 data.
%
%   savere_permutation_paper()
%   savere_permutation_paper('abl_M1_proposed', 'abl_M1_permuted')
%   savere_permutation_paper('abl_M1_proposed', 'case', [3 1 4 2 6 5])

    if nargin < 1 || isempty(baseModelName)
        baseModelName = 'abl_M1_proposed';
    end
    if nargin < 2 || isempty(caseName)
        caseName = 'abl_M1_permuted';
    end
    if nargin < 3
        permOldFromNew = [];
    end
    baseModelName = char(baseModelName);
    caseName = char(caseName);

    fprintf('### Permuted-label simulation started: %s -> %s ###\n', ...
        baseModelName, caseName);

    if exist('ini_permutation_paper.m', 'file')
        fprintf('-> Running ini_permutation_paper.m...\n');
        if ~isempty(permOldFromNew)
            assignin('base', 'PERMUTATION_TEST_MAP', permOldFromNew(:).');
        else
            evalin('base', 'if exist(''PERMUTATION_TEST_MAP'', ''var''), clear(''PERMUTATION_TEST_MAP''); end');
        end
        evalin('base', 'run(''ini_permutation_paper.m'')');
    else
        error('ini_permutation_paper.m not found.');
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
    PERM_OLD_FROM_NEW = evalin('base', 'PERM_OLD_FROM_NEW');
    PERM_NEW_FROM_OLD = evalin('base', 'PERM_NEW_FROM_OLD');

    provenance = struct();
    provenance.modelName = baseModelName;
    provenance.caseName = caseName;
    provenance.createdBy = 'savere_permutation_paper.m';
    provenance.initialization = 'ini_permutation_paper.m';
    provenance.switch_time = 50;
    provenance.perm_old_from_new = PERM_OLD_FROM_NEW;
    provenance.perm_new_from_old = PERM_NEW_FROM_OLD;
    provenance.active_before = active_from_graph(A_raw1, beta1);
    provenance.active_after = active_from_graph(A_raw2, beta2);
    provenance.tau_limits = detect_tau_limits(baseModelName);
    provenance.notes = { ...
        'Relabeling test for assignment-free reconfiguration.', ...
        'The physical scenario is inherited from ini_paper.m, but all agent labels are permuted consistently.', ...
        'New channel i corresponds to old physical label PERM_OLD_FROM_NEW(i).', ...
        'After relabeling, the physical dropout set remains old USV5 and old USV6, while the displayed dropped labels become different.'};

    save(savePath, 'out', 'A_raw1', 'A_raw2', 'beta1', 'beta2', ...
        'PERM_OLD_FROM_NEW', 'PERM_NEW_FROM_OLD', 'provenance', '-v7.3');
    fprintf('-> Saved result: %s\n', savePath);

    fprintf('-> Generating basic metrics for the permuted case...\n');
    Myplot_OE_paper(caseName);
    fprintf('### Permuted-label simulation completed ###\n');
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
