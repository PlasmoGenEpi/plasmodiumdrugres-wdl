version 1.0

task fem_wrapper {
  input {
    String group_name
    File aa_calls
    File loci_group_table
    String docker_image = "community.wave.seqera.io/library/fem_wrapper:9de2d0a72cd7a4d4"
    # Average complexity of infection assumed for every specimen
    Int coi = 3
    # RNG seed for FreqEstimationModel (PGEcore 0.2.0); default 1 matches Nextflow
    Int seed = 1
    String out = "~{group_name}.aa_mlaf.tsv"
    String convergence_out = "~{group_name}.convergence_summary.tsv"
  }

  command <<<
    set -euxo pipefail

    export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

    FreqEstimationModel_wrapper \
      --aa_calls ~{aa_calls} \
      --loci_groups ~{loci_group_table} \
      --mlaf_output ~{out} \
      --convergence_summary_output ~{convergence_out} \
      --coi ~{coi} \
      --seed ~{seed}
  >>>

  output {
    File mlaf = "~{out}"
    File convergence_summary = "~{convergence_out}"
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
