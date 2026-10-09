version 1.0

task estimate_allele_prevalence_naive {
  input {
    String group_name
    File aa_calls
    String docker_image = "community.wave.seqera.io/library/pgecore:e9024a6dc6e9a694"
    String out = "~{group_name}.allele_prev.tsv"
  }

  command <<<
    set -euxo pipefail

    export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

    estimate_allele_prevalence_naive \
      --aa_calls ~{aa_calls} \
      --output ~{out}
  >>>

  output {
    File allele_prevalence = "~{out}"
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
