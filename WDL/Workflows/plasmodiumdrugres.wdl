version 1.0

import "../Tasks/translate_loci_of_interest/translate_loci_of_interest.wdl" as translate_loci_of_interest_t
import "../Tasks/estimate_allele_prevalence_naive/estimate_allele_prevalence_naive.wdl" as estimate_allele_prevalence_naive_t
import "../Subworkflows/pipeline_initialisation.wdl" as pipeline_initialisation_wf
import "../Subworkflows/estimate_mlaf.wdl" as estimate_mlaf_wf
import "../Subworkflows/estimate_slaf.wdl" as estimate_slaf_wf
import "../Subworkflows/merge_and_concat.wdl" as merge_and_concat_wf
import "../Tasks/split_table_by_population_map/split_table_by_population_map.wdl" as split_table_by_population_map_t
import "../Tasks/move_outputs/move_outputs.wdl" as move_outputs_t
import "../Tasks/utils/fail.wdl" as fail_t
import "../Tasks/build_population_assignment/build_population_assignment.wdl" as build_population_assignment_t
import "../Tasks/export_analysis_snapshot/export_analysis_snapshot.wdl" as export_analysis_snapshot_t

workflow plasmodiumdrugres {
   input {
     # Exactly one of these must be provided
     File? pmo
     File? allele_table

     # Required for translation and for allele_table mode
     File? panel_info_bed

     File loci_of_interest_bed
     # Optional: multi-locus estimates are only produced when provided
     File? loci_groups

     File? population_assignment
     String? pmo_population_fields
     String pmo_population_separator = "_"
     String pmo_replicate_libraries = "combine"
     String population_label = "pop1"

     # Optional. A non-empty population_fields list builds population_assignment
     # from this TSV. An explicit population_assignment file overrides it.
     # Omit both to keep today's file inputs.
     File? specimen_metadata
     String? population_fields

     File? targeted_reference
     File? genome_reference

     String mlaf_method = "naive"
     String naive_mlaf_method = "wsaf_prop"
     String slaf_method = "naive"
     String naive_slaf_method = "read_count_prop"
     Boolean collapse_calls_by_summing = true
     String translate_loci_extra_args = ""

     Int? mlbm_wrapper_aa_specimen_occurence_cut_off
     Int fem_coi = 3
     Int fem_seed = 1
     Float? naive_multilocus_wsaf_cut_off
     Int? dcifer_slaf_wrapper_coi_lrank
     Float? dcifer_slaf_wrapper_qstart
     Float? dcifer_slaf_wrapper_tol

     String outdir = "output"

     # Optional: Terra workspace bucket id (e.g. fc-… from gs://fc-…/…). Use when Cromwell
     # localizes File paths and auto-detection from gs:// no longer applies.
     String? workspace_bucket

     # Terra-only snapshot. Omit workspace_name on local Cromwell.
     # workspace_namespace is required when workspace_name is set.
     String? workspace_name
     String? workspace_namespace
   }

   String outdir_sanitized = sub(outdir, "^[A-Za-z0-9_-]+$", "MATCH")
   Boolean outdir_valid = outdir_sanitized == "MATCH"

   if (!outdir_valid) {
     call fail_t.fail as outdir_check_fail {
       input:
         message = "ERROR: outdir may only contain letters, numbers, dashes, and underscores."
     }
   }

   if (mlaf_method != "naive" && mlaf_method != "MLBM" && mlaf_method != "FEM") {
     call fail_t.fail as mlaf_method_check_fail {
       input:
         message = "ERROR: 'mlaf_method' must be one of ['MLBM','FEM','naive']. Provided value: ~{mlaf_method}."
     }
   }

   if (slaf_method != "naive" && slaf_method != "IDM" && slaf_method != "mhaps_freq") {
     call fail_t.fail as slaf_method_check_fail {
       input:
         message = "ERROR: 'slaf_method' must be one of ['IDM','naive','mhaps_freq']. Provided value: ~{slaf_method}."
     }
   }

   if (naive_mlaf_method != "wsaf_prop" && naive_mlaf_method != "presence_absence") {
     call fail_t.fail as naive_mlaf_method_check_fail {
       input:
         message = "ERROR: 'naive_mlaf_method' must be one of ['wsaf_prop','presence_absence']. Provided value: ~{naive_mlaf_method}."
     }
   }

   if (naive_slaf_method != "read_count_prop" && naive_slaf_method != "presence_absence") {
     call fail_t.fail as naive_slaf_method_check_fail {
       input:
         message = "ERROR: 'naive_slaf_method' must be one of ['read_count_prop','presence_absence']. Provided value: ~{naive_slaf_method}."
     }
   }

   # Empty or omitted population_fields is one population. A provided
   # population_assignment file overrides specimen metadata.
   String population_fields_or_empty = select_first([population_fields, ""])
   String population_fields_compact = sub(population_fields_or_empty, "[\\s,]+", "")
   Boolean population_fields_requested = population_fields_compact != ""
   String workspace_name_or_empty = select_first([workspace_name, ""])
   String workspace_namespace_or_empty = select_first([workspace_namespace, ""])
   Boolean workspace_name_provided = sub(workspace_name_or_empty, "\\s+", "") != ""
   Boolean workspace_namespace_provided = sub(workspace_namespace_or_empty, "\\s+", "") != ""

   if (population_fields_requested && !defined(specimen_metadata) && !defined(population_assignment)) {
     call fail_t.fail as population_fields_missing_metadata {
       input:
         message = "ERROR: population_fields is set but specimen_metadata is not, and no population_assignment file was provided. Provide specimen_metadata, provide population_assignment, or leave population_fields empty for one population."
     }
   }

   if (workspace_name_provided && !workspace_namespace_provided) {
     call fail_t.fail as workspace_namespace_missing {
       input:
         message = "ERROR: workspace_namespace is required when workspace_name is set. Omit workspace_name to skip the Terra specimen-table export."
     }
   }

   if (defined(specimen_metadata) && population_fields_requested && !defined(population_assignment)) {
     call build_population_assignment_t.build_population_assignment as t_000_build_population {
       input:
         specimen_metadata = select_first([specimen_metadata]),
         population_fields = population_fields_or_empty,
         separator = pmo_population_separator
     }
   }

   File? population_assignment_resolved = if defined(population_assignment) then population_assignment else t_000_build_population.population_assignment

   if (workspace_name_provided && workspace_namespace_provided && (defined(allele_table) || defined(pmo))) {
     call export_analysis_snapshot_t.export_analysis_snapshot as t_snapshot {
       input:
         workspace_name = workspace_name_or_empty,
         workspace_namespace = workspace_namespace_or_empty,
         call_table = select_first([allele_table, pmo])
     }
   }

   call pipeline_initialisation_wf.pipeline_initialisation as t_001_init {
     input:
       pmo = pmo,
       allele_table = allele_table,
       panel_info_bed = panel_info_bed,
       population_assignment = population_assignment_resolved,
       pmo_population_fields = pmo_population_fields,
       pmo_population_separator = pmo_population_separator,
       pmo_replicate_libraries = pmo_replicate_libraries,
       targeted_reference = targeted_reference,
       genome_reference = genome_reference
   }

   call translate_loci_of_interest_t.translate_loci_of_interest as t_002_translate_loci {
     input:
       output_directory = "translated_loci",
       allele_table = t_001_init.allele_table_final,
       ref_bed = t_001_init.panel_info_bed_final,
       loci_of_interest = loci_of_interest_bed,
       collapse_calls_by_summing = collapse_calls_by_summing,
       extra_args = translate_loci_extra_args
   }

   # -------------------------------------------------------------------------
   # Population splitting (matches Nextflow gating)
   # -------------------------------------------------------------------------
   if (t_001_init.has_population_assignment) {
     call split_table_by_population_map_t.split_table_by_population_map as t_003_split_aa {
       input:
         input_table = t_002_translate_loci.translate_loci_of_interest_output_collapsed_o,
         population_map = select_first([t_001_init.population_assignment_final]),
         output_stub = ".collapsed_amino_acid_calls.tsv.gz"
     }

     if (slaf_method == "mhaps_freq") {
       call split_table_by_population_map_t.split_table_by_population_map as t_004_split_allele {
         input:
           input_table = t_001_init.allele_table_final,
           population_map = select_first([t_001_init.population_assignment_final]),
           output_stub = ".allele_table.tsv.gz",
           expected_population_indices = t_003_split_aa.population_indices
       }
     }
   }

   Array[String] population_indices = if (t_001_init.has_population_assignment) then select_first([t_003_split_aa.population_indices]) else [population_label]
   Array[File] aa_tables = if (t_001_init.has_population_assignment) then select_first([t_003_split_aa.per_pop_tables]) else [t_002_translate_loci.translate_loci_of_interest_output_collapsed_o]
   Array[File] allele_tables_for_mhaps = if ((slaf_method == "mhaps_freq") && t_001_init.has_population_assignment) then select_first([t_004_split_allele.per_pop_tables]) else [t_001_init.allele_table_final]

   # -------------------------------------------------------------------------
   # Per-population estimation (scatter)
   # -------------------------------------------------------------------------
   scatter (i in range(length(population_indices))) {
     call estimate_allele_prevalence_naive_t.estimate_allele_prevalence_naive as t_prev {
       input:
         group_name = population_indices[i],
         aa_calls = aa_tables[i]
     }

     if (defined(loci_groups)) {
       call estimate_mlaf_wf.estimate_mlaf as t_mlaf {
         input:
           mlaf_method = mlaf_method,
           group_name = population_indices[i],
           aa_calls = aa_tables[i],
           loci_groups = select_first([loci_groups]),
           naive_mlaf_method = naive_mlaf_method,
           naive_multilocus_wsaf_cut_off = naive_multilocus_wsaf_cut_off,
           mlbm_wrapper_aa_specimen_occurence_cut_off = mlbm_wrapper_aa_specimen_occurence_cut_off,
           fem_coi = fem_coi,
           fem_seed = fem_seed
       }
     }

     if (slaf_method == "mhaps_freq") {
       call estimate_slaf_wf.estimate_slaf as t_slaf_mhaps {
         input:
           slaf_method = slaf_method,
           group_name = population_indices[i],
           aa_calls = aa_tables[i],
           allele_table = allele_tables_for_mhaps[i],
           loci_of_interest_for_target_for_microhap = t_002_translate_loci.translate_loci_of_interest_output_microhap_map_o,
           naive_slaf_method = naive_slaf_method,
           dcifer_slaf_wrapper_coi_lrank = dcifer_slaf_wrapper_coi_lrank,
           dcifer_slaf_wrapper_qstart = dcifer_slaf_wrapper_qstart,
           dcifer_slaf_wrapper_tol = dcifer_slaf_wrapper_tol
       }
     }

     if (slaf_method != "mhaps_freq") {
       call estimate_slaf_wf.estimate_slaf as t_slaf_other {
         input:
           slaf_method = slaf_method,
           group_name = population_indices[i],
           aa_calls = aa_tables[i],
           naive_slaf_method = naive_slaf_method
       }
     }

     File slaf_file = select_first([t_slaf_other.slaf_output, t_slaf_mhaps.slaf_output])
   }

   call merge_and_concat_wf.merge_and_concat as t_merge_concat {
     input:
       population_indices = population_indices,
       population_index_lookup = t_001_init.population_index_lookup,
       allele_prev_files = t_prev.allele_prevalence,
       slaf_files = slaf_file,
       mlaf_files = t_mlaf.mlaf_output,
       sl_from_ml_files = t_mlaf.sl_from_ml_output
   }

   String ml_summary_path_str = t_merge_concat.ml_summary
   String inferred_fc_bucket = sub(ml_summary_path_str, "^gs://(fc-[^/]+)/.*$", "$1")
   Boolean fc_inferred_from_gs_uri = inferred_fc_bucket != ml_summary_path_str
   Boolean move_use_gcs = defined(workspace_bucket) || fc_inferred_from_gs_uri
   String move_fc_bucket = if defined(workspace_bucket) then select_first([workspace_bucket]) else inferred_fc_bucket

   call move_outputs_t.move_outputs as t_move_outputs {
     input:
       ml_summary = t_merge_concat.ml_summary,
       sl_summary = t_merge_concat.sl_summary,
       raw_sl_summary = t_merge_concat.raw_sl_summary,
       raw_ml_summary = t_merge_concat.raw_ml_summary,
       raw_sl_from_ml_summary = t_merge_concat.raw_sl_from_ml_summary,
       amino_acid_calls = t_002_translate_loci.translate_loci_of_interest_output_amino_o,
       collapsed_amino_acid_calls = t_002_translate_loci.translate_loci_of_interest_output_collapsed_o,
       loci_covered_by_target_samples_info = t_002_translate_loci.translate_loci_of_interest_output_sample_info_o,
       loci_of_interest_for_target_for_microhap = t_002_translate_loci.translate_loci_of_interest_output_microhap_map_o,
       unassigned_specimens = t_003_split_aa.unassigned_specimens,
       output_directory = outdir,
       use_gcs_staging = move_use_gcs,
       fc_workspace_bucket = move_fc_bucket
   }

   output {
     String sl_summary = t_move_outputs.sl_summary_uri
     String ml_summary = t_move_outputs.ml_summary_uri
     String raw_sl_summary = t_move_outputs.raw_sl_summary_uri
     String raw_ml_summary = t_move_outputs.raw_ml_summary_uri
     String raw_sl_from_ml_summary = t_move_outputs.raw_sl_from_ml_summary_uri
     String amino_acid_calls = t_move_outputs.amino_acid_calls_uri
     String collapsed_amino_acid_calls = t_move_outputs.collapsed_amino_acid_calls_uri
     String loci_covered_by_target_samples_info = t_move_outputs.loci_covered_by_target_samples_info_uri
     String loci_of_interest_for_target_for_microhap = t_move_outputs.loci_of_interest_for_target_for_microhap_uri
     # Empty when every specimen was found in the population assignment
     String unassigned_specimens = t_move_outputs.unassigned_specimens_uri
     Int n_unassigned_specimens = select_first([t_003_split_aa.n_unassigned, 0])
     # Present only when workspace_name and workspace_namespace are set.
     File? specimen_table = t_snapshot.specimen_table
     File? call_table_snapshot = t_snapshot.call_table_snapshot
   }
}
