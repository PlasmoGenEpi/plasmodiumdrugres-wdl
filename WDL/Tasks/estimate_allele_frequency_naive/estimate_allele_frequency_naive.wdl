version 1.0

task estimate_allele_frequency_naive {
    input {
        String group_name
        File aa_calls
        String docker_image = "community.wave.seqera.io/library/pgecore:7027edf49864476b"
        String estimate_allele_frequency_naive_method = "read_count_prop" # Options: "read_count_prop" or "presence_absence"
        String out = "~{group_name}.aa_slaf.tsv"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        estimate_allele_frequency_naive \
            --aa_calls ~{aa_calls} \
            --method ~{estimate_allele_frequency_naive_method} \
            --output ~{out}
    >>>

    output {
        File slaf = "~{out}"
    }

    runtime {
        cpu: 1
        memory: "10 GiB"
        disks: "local-disk 10 HDD"
        bootDiskSizeGb: 10
        preemptible: 3
        maxRetries: 1
        docker: docker_image
    }
}
