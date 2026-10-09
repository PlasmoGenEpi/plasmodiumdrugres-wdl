version 1.0

task dcifer_slaf_wrapper {
  input {
    String group_name
    File allele_table
    String docker_image = "community.wave.seqera.io/library/dcifer_slaf_wrapper:d418b71ff1cb5828"
    String out = "~{group_name}.mhaps_slaf.tsv"

    Int? coi_lrank
    Float? qstart
    Float? tol
  }

  command <<<
    set -euxo pipefail

    export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

    dcifer_slaf_wrapper \
      --allele_table ~{allele_table} \
      --slaf_output ~{out} \
      ~{"--coi_lrank " + coi_lrank} \
      ~{"--qstart " + qstart} \
      ~{"--tol " + tol}
  >>>

  output {
    File mhaps_slaf = "~{out}"
  }

  runtime {
    cpu: 2
    memory: "20 GiB"
    disks: "local-disk 20 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
