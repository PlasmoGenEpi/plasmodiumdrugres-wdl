version 1.0

task slaf_from_mhaps_freqs {
  input {
    String group_name
    File mhaps_slaf_fnp
    File loci_of_interest_per_microhaps_fnp
    String docker_image = "community.wave.seqera.io/library/pgecore:e9024a6dc6e9a694"
    String out = "~{group_name}.slaf.tsv"
  }

  command <<<
    set -euxo pipefail

    export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

    slaf_from_mhaps_freqs \
      --mhaps_slaf ~{mhaps_slaf_fnp} \
      --loci_of_interest_per_microhaps ~{loci_of_interest_per_microhaps_fnp} \
      --slaf_output ~{out}
  >>>

  output {
    File slaf = "~{out}"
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
