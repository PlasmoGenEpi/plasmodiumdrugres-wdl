# plasmodiumdrugres (WDL)

This pipeline is a WDL replicate of the Nextflow [nf-core/plasmodiumdrugres](https://github.com/nf-core/plasmodiumdrugres) pipeline (aligned to the PGEcore 0.2.0 / pmotools 1.2.1 tip). Inputs, outputs, and methods match the Nextflow version and both produce equivalent results on the same data; see [PLASMODIUMDRUGRES_INTERFACE.md](PLASMODIUMDRUGRES_INTERFACE.md) for the WDL input contract (also shown on the Dockstore workflow page).

It estimates single- and multi-locus allele frequencies at drug-resistance loci from PMO or allele-table input, and is intended for running on **Terra** via **Dockstore**.

## Inputs at a glance

- Provide **exactly one** of `pmo` or `allele_table`.
- Always provide `loci_of_interest_bed`. Provide `loci_groups` to get multi-locus estimates.
- If using `allele_table`, also provide `panel_info_bed`.
- For per-population results, provide `population_assignment`, or `specimen_metadata` with `population_fields`, or (PMO mode only) `pmo_population_fields`. Leave the new inputs unset to keep the previous file inputs.
- Optional: `mlaf_method` (`naive`, `MLBM`, `FEM`) and `slaf_method` (`naive`, `IDM`, `mhaps_freq`); defaults match the Nextflow pipeline.

## Outputs

The workflow returns **`gs://` URIs** for the summaries, raw summaries, translated loci tables and unassigned specimens report,, staged under `<outdir>/<timestamp>/` in your workspace bucket. See [PLASMODIUMDRUGRES_INTERFACE.md](PLASMODIUMDRUGRES_INTERFACE.md#outputs) for the full list.

## Repository layout

| Path | Purpose |
|------|---------|
| `WDL/Workflows/plasmodiumdrugres.wdl` | Main workflow |
| `bin/` | Helper scripts baked into the `scripts-r` / `scripts-pmo` images |
| `Dockerfile` | Thin helper images (Seqera base + `bin/`) |
| `PLASMODIUMDRUGRES_INTERFACE.md` | User-facing inputs and outputs |
| `TERRA_NEXT_STEPS.md` | Maintainer notes (GitHub, DockerHub, Dockstore setup) |
