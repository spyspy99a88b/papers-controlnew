function run_reference_replot(includeHighlight)
%RUN_REFERENCE_REPLOT Regenerate figures from copied reference results.
% This entry point does not rerun Simulink models or overwrite result MAT files.
%
% run_reference_replot(false) is the default and preserves the manually edited
% highlight figure documented in reference_fencing/CURRENT_SIMULATION_HANDOFF.md.
% run_reference_replot(true) also calls plot_m1_highlight_figures and may
% overwrite FigH1_Spatiotemporal_Trajectory.pdf.

if nargin < 1
    includeHighlight = false;
end

rootDir = fileparts(mfilename('fullpath'));
refDir = fullfile(rootDir, 'reference_fencing');

if ~isfolder(refDir)
    error('Reference simulation folder not found: %s', refDir);
end

oldDir = pwd;
cleanupObj = onCleanup(@() cd(oldDir));
cd(refDir);

requiredFiles = { ...
    fullfile('sim_results', 'abl_M1_proposed_res.mat'), ...
    fullfile('sim_results', 'abl_M2_fixedObserver_res.mat'), ...
    fullfile('sim_results', 'abl_M3_fixedGuidance_res.mat'), ...
    fullfile('sim_results', 'abl_M4_rigidPPC_res.mat')};

for k = 1:numel(requiredFiles)
    if ~isfile(requiredFiles{k})
        error('Missing copied result file: %s', requiredFiles{k});
    end
end

fprintf('Replotting copied reference simulation figures...\n');
Myplot_OE_paper('abl_M1_proposed');
plot_m1_publication_refined('abl_M1_proposed');
compare_ablation_paper();

if includeHighlight
    warning(['plot_m1_highlight_figures may overwrite the manually edited ', ...
        'FigH1_Spatiotemporal_Trajectory.pdf.']);
    plot_m1_highlight_figures('abl_M1_proposed');
else
    fprintf('Skipped highlight replot to preserve manually edited FigH1 PDF.\n');
end

fprintf('Reference replot complete.\n');
end
