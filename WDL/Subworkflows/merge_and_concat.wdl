version 1.0

import "../Tasks/merge_tables/merge_tables.wdl" as merge_tables_t
import "../Tasks/concat_tables/concat_tables.wdl" as concat_tables_t

workflow merge_and_concat {
  input {
    Array[String] population_indices
    File? population_index_lookup
    Array[File] allele_prev_files
    Array[File] slaf_files
    Array[File?] mlaf_files
    Array[File?] sl_from_ml_files
    String docker_image
  }

  scatter (i in range(length(population_indices))) {
    call merge_tables_t.merge_tables as merge_one {
      input:
        pop_index = population_indices[i],
        population_index_lookup = population_index_lookup,
        allele_prev = allele_prev_files[i],
        slaf = slaf_files[i],
        mlaf = mlaf_files[i],
        sl_from_ml = sl_from_ml_files[i],
        docker_image = docker_image
    }
  }

  call concat_tables_t.concat_tables as concat_all {
    input:
      sl_files = merge_one.sl_summary,
      ml_files = merge_one.ml_summary,
      sl_from_ml_files = merge_one.sl_from_ml_summary,
      docker_image = docker_image
  }

  output {
    File sl_summary = concat_all.sl_summary
    File ml_summary = concat_all.ml_summary
    File raw_sl_summary = concat_all.raw_sl_summary
    File raw_ml_summary = concat_all.raw_ml_summary
    File raw_sl_from_ml_summary = concat_all.raw_sl_from_ml_summary
  }
}
