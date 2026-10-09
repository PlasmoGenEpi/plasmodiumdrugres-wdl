version 1.0

task idm_wrapper {
    input {
        String group_name
        File aa_calls
        String docker_image = "community.wave.seqera.io/library/idm_wrapper:1a9e1a40d75bade3"
        String slaf_output = "~{group_name}.aa_slaf.tsv"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        IDM_wrapper \
            --aa_calls ~{aa_calls} \
            --slaf_output ~{slaf_output}
    >>>

    output {
        File slaf = "~{slaf_output}"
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
