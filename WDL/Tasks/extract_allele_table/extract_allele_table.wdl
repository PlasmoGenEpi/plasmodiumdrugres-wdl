version 1.0

task extract_allele_table {
    input {
        File pmo
        # Seqera pmotools image + this repo's bin/
        String docker_image = "plasmogenepi/plasmodiumdrugres-wdl:scripts-pmo"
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

        python3 /opt/plasmodiumdrugres/bin/pmo_allele_table_to_specimens.py \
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
