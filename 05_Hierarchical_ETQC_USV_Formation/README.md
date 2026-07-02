# Hierarchical ETQC USV Formation Manuscript

This folder contains an initial LaTeX scaffold for:

`Hierarchical Event-Triggered Robust Formation Control of Underactuated USVs Under Quantized, Delayed, and Lossy Communication`

## Build

From this directory:

```powershell
latexmk -pdf -interaction=nonstopmode main.tex
```

Manual sequence:

```powershell
pdflatex -interaction=nonstopmode main.tex
bibtex main
pdflatex -interaction=nonstopmode main.tex
pdflatex -interaction=nonstopmode main.tex
```

## File Map

- `main.tex`: IEEEtran wrapper and package setup.
- `sections/00_abstract.tex`: initial abstract placeholder.
- `sections/01_introduction.tex`: motivation, gap, contributions, organization.
- `sections/02_related_work.tex`: literature positioning and gap statement.
- `sections/03_problem_formulation.tex`: USV model, graph, assumptions, objective.
- `sections/04_hierarchical_communication.tex`: quantizer, PETM, loss/delay cache.
- `sections/05_controller_design.tex`: guidance, ESO/DOB, robust controller, control ETM.
- `sections/06_stability_analysis.tex`: theorem skeleton and proof route.
- `sections/07_simulation_studies.tex`: simulation setup, baselines, metrics, figure plan.
- `sections/08_conclusion.tex`: conclusion placeholder.
- `sections/09_declarations.tex`: data/code/funding/COI/author/AI disclosure placeholders.
- `sections/app_a_proof_details.tex`: proof-detail appendix placeholder.
- `sections/app_b_simulation_parameters.tex`: simulation-parameter appendix.
- `references.bib`: compile-ready bibliography placeholders.

## Important Citation Note

The bibliography is intentionally marked as placeholder metadata. Before using this manuscript for submission, verify every cited item against DOI, publisher, or official database records and replace placeholder entries with full BibTeX records.

## Next Manuscript Tasks

1. Fix the exact USV model and notation.
2. Choose ESO or DOB and remove mixed terminology.
3. Derive the final backstepping/dynamic-surface controller.
4. Complete the Lyapunov inequalities and constants.
5. Implement simulations and replace figure placeholders.
6. Verify all bibliography metadata and citation claims.
