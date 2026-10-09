# Next steps: GitHub, Dockstore, and Terra

## GitHub repo setup

- **Default branch**: use `main` (this repo’s CI expects `main`).
- **Tagging/versioning**: create a release/tag whenever you want a stable Dockstore version (e.g. `v0.1.0`, `v1.0.0`).
- **CI**: confirm GitHub Actions runs `Validate WDLs` on push/PR.

## Containers and pipeline scripts

There is no separate image for the WDL. Each task's `docker_image` default is the container used by the matching nf-core/plasmodiumdrugres module (see `conf/containers_docker_amd64.config` in that repo), and helper scripts are downloaded from that repo's `bin/` via the workflow input `bin_url`, pinned to a commit.

When updating to a new nf-core/plasmodiumdrugres release:

- Update the `docker_image` defaults in `WDL/Tasks/*/*.wdl` to the new module containers.
- Update the commit in the `bin_url` default in `WDL/Workflows/plasmodiumdrugres.wdl`.

## Dockstore setup

- Ensure `.dockstore.yml` is present at repo root and references:
  - `primaryDescriptorPath: /WDL/Workflows/plasmodiumdrugres.wdl`
  - `readMePath: /PLASMODIUMDRUGRES_INTERFACE.md`
- In Dockstore:
  - Register the GitHub repo
  - Enable automatic refresh on new tags/releases
  - Select the `plasmodiumdrugres` workflow entry

## Terra setup + running

### 1) Add workflow from Dockstore

- In Terra, open your workspace → **Workflows** tab → find/import from Dockstore.

### 2) Provide inputs

See `PLASMODIUMDRUGRES_INTERFACE.md` for the input contract. Key rules:

- Provide **exactly one** of `pmo` or `allele_table`.
- Always provide `loci_of_interest_bed`; provide `loci_groups` for multi-locus estimates.
- If using `allele_table`, also provide `panel_info_bed`.
- To run per-population, provide either:
  - `population_assignment`, or
  - `pmo_population_fields` (with `pmo`)

### 3) Outputs

The workflow stages its deliverables into **`gs://<workspace bucket>/<outdir>/<timestamp>/`** (see `move_outputs` / `mad4hatter-wdl` pattern), using the same layout as the Nextflow `outdir`, and exposes each as a **`String` `gs://` URI** in the Job Manager: `sl_summary`, `ml_summary`, `raw_sl_summary`, `raw_ml_summary`, `raw_sl_from_ml_summary`, `amino_acid_calls`, `collapsed_amino_acid_calls`, `loci_covered_by_target_samples_info`, `loci_of_interest_for_target_for_microhap`, `unassigned_specimens`. Set **`outdir`** in inputs (default `output`; only letters, numbers, `_`, `-`).

### 4) Debugging

- Use the **Job History** page to inspect failed calls.
- For task-level debugging, check:
  - `stderr`, `stdout`, and `commandScript` in the Cromwell metadata
- If a run fails because a helper script is missing, check that `bin_url` points at a commit of nf-core/plasmodiumdrugres that matches the task containers.

