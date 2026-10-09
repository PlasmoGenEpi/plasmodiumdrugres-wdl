version 1.0

task translate_loci_of_interest {
    input {
        String output_directory = "translated_loci"
        File allele_table
        File ref_bed
        File loci_of_interest
        String docker_image = "community.wave.seqera.io/library/translate_loci_of_interest:b373d6f56b2b4b34"
        Boolean collapse_calls_by_summing = true
        String extra_args = ""
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        translate_loci_of_interest \
            --allele_table ~{allele_table} \
            --ref_bed ~{ref_bed} \
            --loci_of_interest ~{loci_of_interest} \
            --output_dir ~{output_directory} \
            ~{if collapse_calls_by_summing then "--collapse_calls_by_summing" else ""} \
            ~{extra_args}
    >>>

    output {
        File translate_loci_of_interest_output_amino_o = "~{output_directory}/amino_acid_calls.tsv.gz"
        File translate_loci_of_interest_output_collapsed_o = "~{output_directory}/collapsed_amino_acid_calls.tsv.gz"
        File translate_loci_of_interest_output_sample_info_o = "~{output_directory}/loci_covered_by_target_samples_info.tsv"
        File translate_loci_of_interest_output_microhap_map_o = "~{output_directory}/loci_of_interest_for_target_for_microhap.tsv.gz"
    }

    runtime {
        cpu: 1
        memory: "10 GiB"
        disks: "local-disk 20 HDD"
        bootDiskSizeGb: 10
        preemptible: 3
        maxRetries: 1
        docker: docker_image
    }
}
