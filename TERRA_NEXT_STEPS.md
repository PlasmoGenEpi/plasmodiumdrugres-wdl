# Next steps: GitHub, Dockstore, and Terra

## GitHub repo setup

- **Default branch**: use `main` (this repo’s CI expects `main`).
- **Tagging/versioning**: create a release/tag whenever you want a stable Dockstore version (e.g. `v0.1.0`, `v1.0.0`).
- **CI**: confirm GitHub Actions runs `Validate WDLs` on push/PR.

## Containers and pipeline scripts

- Estimation / PGEcore tasks use the Seqera Containers images from nf-core/plasmodiumdrugres (`conf/containers_docker_amd64.config`).
- Tasks that need this repo's `bin/` scripts use thin helper images built from those bases:
  - `plasmogenepi/plasmodiumdrugres-wdl:scripts-r` (from Seqera `tidyverse_tables`)
  - `plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo` (from Seqera `pmotools`)

Build and push (Terra needs `linux/amd64`):

```bash
docker build --platform linux/amd64   --build-arg BASE_IMAGE=community.wave.seqera.io/library/tidyverse_tables:c07d709009059eb9   -t plasmogenepi/plasmodiumdrugres-wdl:scripts-r .
docker build --platform linux/amd64   --build-arg BASE_IMAGE=community.wave.seqera.io/library/pmotools:b396e7b3d4cedca6   -t plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo .
docker push plasmogenepi/plasmodiumdrugres-wdl:scripts-r
docker push plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo
```

When updating to a new nf-core/plasmodiumdrugres release:

- Update Seqera `docker_image` defaults in `WDL/Tasks/*/*.wdl` to the new module containers.
- Refresh `bin/` from that release, update `BASE_IMAGE` digests in the build commands / Dockerfile comments, rebuild and push the two helper tags.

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
- To run per-population, provide one of:
  - `population_assignment`, or
  - `specimen_metadata` with `population_fields` (a blank requested column stops the run), or
  - `pmo_population_fields` (with `pmo`)
- A provided `population_assignment` file overrides specimen metadata. Leave `specimen_metadata` and `population_fields` unset to keep the previous inputs, including on local Cromwell.
- Optional Terra snapshot: set `workspace_name` and `workspace_namespace` to export the specimen table and keep a copy of the input call table. Omit `workspace_name` and that task is skipped.

### 3) Outputs

The workflow stages its deliverables into **`gs://<workspace bucket>/<outdir>/<timestamp>/`** (see `move_outputs` / `mad4hatter-wdl` pattern), using the same layout as the Nextflow `outdir`, and exposes each as a **`String` `gs://` URI** in the Job Manager: `sl_summary`, `ml_summary`, `raw_sl_summary`, `raw_ml_summary`, `raw_sl_from_ml_summary`, `amino_acid_calls`, `collapsed_amino_acid_calls`, `loci_covered_by_target_samples_info`, `loci_of_interest_for_target_for_microhap`, `unassigned_specimens`. Set **`outdir`** in inputs (default `output`; only letters, numbers, `_`, `-`).

### 4) Debugging

- Use the **Job History** page to inspect failed calls.
- For task-level debugging, check:
  - `stderr`, `stdout`, and `commandScript` in the Cromwell metadata
- If a run fails because a helper script is missing, confirm the task is using `plasmogenepi/plasmodiumdrugres-wdl:scripts-r` or `:scripts-pmo` and that those tags were rebuilt after the last `bin/` change.

