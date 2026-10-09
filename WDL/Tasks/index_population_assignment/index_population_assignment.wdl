version 1.0

task index_population_assignment {
  input {
    File population_map
    String docker_image = "community.wave.seqera.io/library/r_tidyverse:7733a7ba430c76e1"
    # nf-core/plasmodiumdrugres bin/ directory (raw GitHub URL at a pinned commit)
    String bin_url
    File index_script = "~{bin_url}/index_population_assignment.R"
  }

  command <<<
    set -euxo pipefail

    Rscript ~{index_script} \
      --population_map ~{population_map} \
      --population_col population \
      --identifier_col specimen_name \
      --indexed_output population_map_indexed.tsv \
      --lookup_output population_index_lookup.tsv
  >>>

  output {
    File population_map_indexed = "population_map_indexed.tsv"
    File population_index_lookup = "population_index_lookup.tsv"
  }

  runtime {
    cpu: 1
    memory: "2 GiB"
    disks: "local-disk 10 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
