version 1.0

task index_population_assignment {
  input {
    File population_map
    # Seqera tidyverse_tables image + this repo's bin/
    String docker_image = "plasmogenepi/plasmodiumdrugres-wdl:scripts-r"
  }

  command <<<
    set -euxo pipefail

    Rscript /opt/plasmodiumdrugres/bin/index_population_assignment.R \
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
