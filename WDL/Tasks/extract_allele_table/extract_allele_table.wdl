version 1.0

task extract_allele_table {
    input {
        File pmo
        String docker_image = "community.wave.seqera.io/library/pmotools:49e8a88de6f47183"
    # nf-core/plasmodiumdrugres bin/ directory (raw GitHub URL at a pinned commit)
    String bin_url
    File pmo_allele_table_to_specimens_script = "~{bin_url}/pmo_allele_table_to_specimens.py"
        String replicate_libraries = "combine" # Options: "combine" or "max_reads"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        pmotools-python extract_allele_table \
            --file ~{pmo} \
            --microhap_fields "reads" \
            --default_base_col_names library_sample_name,target_name,seq \
            --specimen_info_meta_fields specimen_name \
            --output pmo_allele_table.tsv

        python3 ~{pmo_allele_table_to_specimens_script} \
            --input pmo_allele_table.tsv \
            --method ~{replicate_libraries} \
            --output allele_table.tsv
    >>>

    output {
        File allele_table_o = "allele_table.tsv"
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
