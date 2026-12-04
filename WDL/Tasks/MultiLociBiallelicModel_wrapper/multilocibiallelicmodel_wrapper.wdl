version 1.0

task multilocibiallelicmodel_wrapper {
    input {
        String group_name
        File aa_calls
        File loci_group_table
        String docker_image = "community.wave.seqera.io/library/mlbm_wrapper:649ab7bbd21e183c"
        Int? aa_specimen_occurence_cut_off
        String out = "~{group_name}.aa_mlaf.tsv"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        MultiLociBiallelicModel_wrapper \
            --aa_calls ~{aa_calls} \
            --loci_groups ~{loci_group_table} \
            --mlaf_output ~{out} \
            ~{"--aa_sample_occurence_cut_off " + aa_specimen_occurence_cut_off}
    >>>

    output {
        File mlaf = "~{out}"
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
