# PlasmodiumDrugRes WDL interface (parity with Nextflow)

This document defines the **user-facing inputs and outputs** for the WDL implementation of the `plasmodiumdrugres` pipeline, and how these map to [nf-core/plasmodiumdrugres](https://github.com/nf-core/plasmodiumdrugres) (dev tip matching the PGEcore 0.2.0 / pmotools 1.2.1 bump).

**Source of truth (Nextflow)**:

- Parameter schema: `nextflow_schema.json`
- Defaults: `nextflow.config` and `conf/tools.config`
- Workflow wiring / branching: `workflows/plasmodiumdrugres.nf`
- Input validation and PMO/population-field normalization: `subworkflows/local/utils_nfcore_plasmodiumdrugres_pipeline/main.nf`

Estimation tasks use the same Seqera Containers images as the matching nf-core/plasmodiumdrugres modules. Tasks that need this repo's helper scripts run in thin images (`plasmogenepi/plasmodiumdrugres-wdl:scripts-r` and `:scripts-pmo`) that layer `bin/` onto those Seqera bases, so both pipelines produce equivalent results.

## Inputs

### Required: choose exactly one input mode

Provide **exactly one** of:

- **`pmo`** (`File`): PMO JSON file (plain or gzip-compressed).
- **`allele_table`** (`File`): TSV containing microhaplotypes (`specimen_name`, `target_name`, `seq`, `reads`). When using this mode, `panel_info_bed` is also required.

### Required files

- **`loci_of_interest_bed`** (`File`): BED of loci of interest (single-locus estimates are computed at these loci). Required columns: `#chrom`, `start`, `end`, `strand`, `gene_id`, `aa_position`. Each locus must span 3 bases (`end - start == 3`). `name`, `length`, and `gene` are optional.

### Optional files

- **`loci_groups`** (`File?`): TSV defining multi-locus groups (`group_id`, `gene_id`, `aa_position`). Multi-locus estimates are only computed when this is provided; otherwise `ml_summary.tsv` is header-only.

### Required iff using `allele_table`

- **`panel_info_bed`** (`File`): BED defining panel target coordinates and reference sequences. Required columns: `#chrom`, `start`, `end`, `target_name`, `length`, `strand`, `ref_seq`.

### Optional grouping / population splitting

You can run either:

- **Single population** (default): no splitting is performed; results are labeled using `population_label` (default `pop1`).
- **Per-population**: split input tables by population and compute outputs for each population.

Inputs controlling this:

- **`population_assignment`** (`File?`): TSV mapping `specimen_name` → `population`. Specimens not in this file are excluded from all outputs and listed in `unassigned_specimens.txt`. When this file is provided it is used as-is, including on local Cromwell.
- **`specimen_metadata`** (`File?`): TSV of specimen rows. Used only with a non-empty `population_fields` list, and only when `population_assignment` is not provided. The id column is the first of `specimen_name`, `specimen_id`, or `entity:specimen_id` (a Terra entity export).
- **`population_fields`** (`String?`): comma-separated specimen-metadata columns, for example `collection_country` or `collection_country,collection_date`. Empty or omitted means one population. A blank value in a requested column stops the run and names those specimens. The task writes `population_assignment` with columns `specimen_name` and `population`, joining the columns with `pmo_population_separator`.
- **`pmo_population_fields`** (`String?`, default `null`): comma-separated list of PMO specimen metadata fields; used **only** when `pmo` is provided and neither `population_assignment` nor the specimen-metadata path above was used.
- **`pmo_population_separator`** (`String`, default `_`): join string used when building the population label from `population_fields` or `pmo_population_fields`.
- **`population_label`** (`String`, default `pop1`): used only when no population assignment is available.

**Branching rule**:

- An explicit `population_assignment` file wins.
- Otherwise, if `specimen_metadata` and a non-empty `population_fields` are both set, the workflow builds `population_assignment` before the rest of the pipeline.
- Otherwise `has_population_assignment = (pmo is provided AND pmo_population_fields is provided)`.
- If `population_fields` is non-empty and both `specimen_metadata` and `population_assignment` are omitted, the run stops.
- Omitting `specimen_metadata` and `population_fields` leaves the previous file inputs unchanged, including on local Cromwell. Frequency methods are unchanged.

### PMO options

- **`pmo_replicate_libraries`** (`String`, default `combine`): how specimens with more than one library sample are handled. `combine` sums the reads of identical microhaplotypes across libraries; `max_reads` keeps only the library sample with the most reads.

### Optional references (PMO mode only)

These are used when generating a panel BED from PMO and adding reference sequences to it:

- **`targeted_reference`** (`File?`, default `null`): FASTA containing only the targets.
- **`genome_reference`** (`File?`, default `null`): FASTA containing the full genome.

Behavior (parity target):

- If neither is provided, reference sequences are taken from the PMO.
- If both are provided, prefer `targeted_reference` (Nextflow warns and prefers targeted reference).

### Method selection (defaults from Nextflow)

- **`mlaf_method`** (`String`, default `naive`): one of `naive`, `MLBM`, `FEM`.
  - **`naive_mlaf_method`** (`String`, default `wsaf_prop`): `wsaf_prop` or `presence_absence`, passed to the naive multi-locus method.
- **`slaf_method`** (`String`, default `naive`): one of `naive`, `IDM`, `mhaps_freq`.
  - **`naive_slaf_method`** (`String`, default `read_count_prop`): `read_count_prop` or `presence_absence`, passed to the naive single-locus method.
  - `mhaps_freq` uses DCIFER.

### Optional tuning parameters (passed through to scripts)

- **`collapse_calls_by_summing`** (`Boolean`, default `true`): sum amino acid calls across all targets covering a locus; when `false`, the target with the highest read count is used.
- **`translate_loci_extra_args`** (`String`, default `""`)
- **`mlbm_wrapper_aa_specimen_occurence_cut_off`** (`Int?`, default `null`; script default `0`)
- **`fem_coi`** (`Int`, default `3`): average complexity of infection assumed for every specimen by FEM.
- **`fem_seed`** (`Int`, default `1`): RNG seed for FreqEstimationModel when `mlaf_method` is `FEM` (written into the FEM convergence summary).
- **`naive_multilocus_wsaf_cut_off`** (`Float?`, default `null`; script default `0.70`)
- **`dcifer_slaf_wrapper_coi_lrank`** (`Int?`, default `null`; script default `2`)
- **`dcifer_slaf_wrapper_qstart`** (`Float?`, default `null`; script default `0.5`)
- **`dcifer_slaf_wrapper_tol`** (`Float?`, default `null`; script default `1e-4`)

### Containers

Helper scripts under `bin/` are baked into `plasmogenepi/plasmodiumdrugres-wdl:scripts-r` (R/tidyverse tasks) and `:scripts-pmo` (PMO/Python tasks). Rebuild those tags when `bin/` or the underlying Seqera base images change.

### Output directory convention

To mimic Nextflow’s `outdir` organization (even though Terra does not require explicit staging), the WDL workflow will write deliverables under:

- **`outdir`** (`String`, default `output`)

## Outputs

On **Terra**, the workflow exposes its outputs as **`String` URIs** from the staging step (same idea as `mad4hatter-wdl` `move_outputs`). When Cromwell sees a `gs://fc-…/…` path for the merged `ml_summary`, files are copied with **`gcloud`** to **`gs://fc-…/<outdir>/<timestamp>/`**, using the same layout as the Nextflow `outdir`. On **local Cromwell** (paths like `/Users/…` or `tests/input/…`), the same task uses **`cp`** into **`<execution_dir>/<outdir>/<timestamp>/`** and outputs absolute local paths instead.

Optional input **`workspace_bucket`** (`String?`): set to the workspace bucket id (e.g. `fc-15e572f9-33a3-4a1e-8534-099df773bfbf`, no `gs://` prefix) if your backend localizes files before WDL evaluates paths and automatic `gs://fc-…` detection fails—then GCS staging is forced.

Optional Terra snapshot inputs **`workspace_name`** and **`workspace_namespace`** (`String?`). The export task runs only when `workspace_name` is non-blank. `workspace_namespace` (the Terra billing project / workspace namespace) is required in that case. The task reads the `specimen` entity table from the FireCloud API and copies the input call table (the `allele_table` when that input is set, otherwise the `pmo`) to a new output file. Omit `workspace_name` on local Cromwell; the task is not started and the other outputs are unchanged.

`outdir` must be alphanumeric plus `_` or `-` only (validated at workflow start).

Workflow output names (each value is a `gs://…` path to the file):

- **`sl_summary`** → `sl_summary.tsv`
- **`ml_summary`** → `ml_summary.tsv`
- **`raw_sl_summary`** → `raw_summaries/raw_sl_summary.tsv`
- **`raw_ml_summary`** → `raw_summaries/raw_ml_summary.tsv`
- **`raw_sl_from_ml_summary`** → `raw_summaries/raw_sl_from_ml_summary.tsv`
- **`amino_acid_calls`** → `translated_loci/amino_acid_calls.tsv.gz`
- **`collapsed_amino_acid_calls`** → `translated_loci/collapsed_amino_acid_calls.tsv.gz`
- **`loci_covered_by_target_samples_info`** → `translated_loci/loci_covered_by_target_samples_info.tsv`
- **`loci_of_interest_for_target_for_microhap`** → `translated_loci/loci_of_interest_for_target_for_microhap.tsv.gz`
- **`unassigned_specimens`** → `unassigned_specimens.txt` (empty string when every specimen was assigned a population)
- **`n_unassigned_specimens`** (`Int`): number of specimens excluded because they were missing from the population assignment
- **`specimen_table`** (`File?`): Terra `specimen` entity TSV. Null unless `workspace_name` and `workspace_namespace` are set.
- **`call_table_snapshot`** (`File?`): copy of the input call table from the same Terra-only task. Null unless that task runs, so an analysis set can keep the calls this run used.

`sl_summary.tsv` and `ml_summary.tsv` hold the standardized columns; `raw_summaries/` keeps the full tool-specific columns (including the single-locus frequencies derived from the multi-locus estimates). Per-population merge artifacts are computed inside the run but are **not** listed as workflow outputs.
