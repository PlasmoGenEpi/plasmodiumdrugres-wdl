version 1.0

task multilocus_prevfreq_naive {
    input {
        String group_name
        File aa_calls
        File loci_groups
        String docker_image = "community.wave.seqera.io/library/pgecore:e9024a6dc6e9a694"
        String method = "wsaf_prop" # Options: "wsaf_prop" or "presence_absence"
        Float? wsaf_cut_off
        String mlaf_out = "~{group_name}.aa_mlaf.tsv"
        String sl_from_ml_out = "~{group_name}.aa_sl_from_ml.tsv"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        multilocus_prevfreq_naive \
            --aa_calls ~{aa_calls} \
            --loci_groups ~{loci_groups} \
            --output ~{mlaf_out} \
            --single_locus_output ~{sl_from_ml_out} \
            --method ~{method} \
            ~{"--wsaf_cut_off " + wsaf_cut_off}
    >>>

    output {
        File mlaf = "~{mlaf_out}"
        File sl_from_ml = "~{sl_from_ml_out}"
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
