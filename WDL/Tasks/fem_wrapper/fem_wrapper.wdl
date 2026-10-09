version 1.0

task fem_wrapper {
  input {
    String group_name
    File aa_calls
    File loci_group_table
    String docker_image = "community.wave.seqera.io/library/fem_wrapper:5fbe1aa4f80981ca"
    # Average complexity of infection assumed for every specimen
    Int coi = 3
    String out = "~{group_name}.aa_mlaf.tsv"
  }

  command <<<
    set -euxo pipefail

    export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

    FreqEstimationModel_wrapper \
      --aa_calls ~{aa_calls} \
      --loci_groups ~{loci_group_table} \
      --mlaf_output ~{out} \
      --coi ~{coi}
  >>>

  output {
    File mlaf = "~{out}"
  }

  runtime {
    cpu: 1
    memory: "10 GiB"
    disks: "local-disk 10 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
