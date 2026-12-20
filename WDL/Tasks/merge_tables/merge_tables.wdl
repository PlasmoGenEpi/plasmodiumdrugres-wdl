version 1.0

task merge_tables {
  input {
    # Internal population index (popidx_###) or, without a population assignment, the population label
    String pop_index
    File? population_index_lookup
    File allele_prev
    File slaf
    File? mlaf
    File? sl_from_ml
    String docker_image = "plasmogenepi/plasmodiumdrugres-wdl:scripts-r"
  }

  command <<<
    set -euxo pipefail

    lookup="~{population_index_lookup}"
    if [ -n "${lookup}" ] && [ -s "${lookup}" ]; then
      true_population=$(awk -F'\t' -v idx="~{pop_index}" '$1==idx {gsub(/\r/, "", $2); print $2; exit}' "${lookup}")
    else
      true_population="~{pop_index}"
    fi

    Rscript /opt/plasmodiumdrugres/bin/merge_tables.R \
      --freq_table ~{slaf} \
      --population "${true_population}" \
      --prev_table ~{allele_prev} \
      --output "~{pop_index}.sl_summary.tsv"

    mlaf_table="~{mlaf}"
    if [ -n "${mlaf_table}" ]; then
      Rscript /opt/plasmodiumdrugres/bin/add_population_column.R \
        --table "${mlaf_table}" \
        --population "${true_population}" \
        --output "~{pop_index}.ml_summary.tsv"
    else
      printf 'population\tgroup_id\tvariant\tfreq\n' > "~{pop_index}.ml_summary.tsv"
    fi

    sl_from_ml_table="~{sl_from_ml}"
    if [ -n "${sl_from_ml_table}" ]; then
      Rscript /opt/plasmodiumdrugres/bin/add_population_column.R \
        --table "${sl_from_ml_table}" \
        --population "${true_population}" \
        --output "~{pop_index}.sl_from_ml_summary.tsv"
    else
      printf 'population\tgroup_id\tvariant\tsample_total\tallele_total\tallele_count\tsample_count\tfreq\tprev\n' > "~{pop_index}.sl_from_ml_summary.tsv"
    fi
  >>>

  output {
    File sl_summary = "~{pop_index}.sl_summary.tsv"
    File ml_summary = "~{pop_index}.ml_summary.tsv"
    File sl_from_ml_summary = "~{pop_index}.sl_from_ml_summary.tsv"
  }

  runtime {
    cpu: 1
    memory: "4 GiB"
    disks: "local-disk 10 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
