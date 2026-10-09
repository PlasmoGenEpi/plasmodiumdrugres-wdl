version 1.0

task add_ref_seqs_with_fasta {
    input {
        File ref_bed
        File fasta
        String docker_image = "community.wave.seqera.io/library/add_ref_seqs_biostrings:18ac1e5b6fdf043b"
        String out_bed = "ref_bed_with_seqs.bed"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        add_ref_seqs_with_targeted_ref_fasta \
            --target_fasta ~{fasta} \
            --ref_bed ~{ref_bed} \
            --output ~{out_bed}
    >>>

    output {
        File add_ref_seq_to_ref_bed_table_output = "~{out_bed}"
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

task add_ref_seqs_with_genome {
    input {
        File ref_bed
        File genome
        String docker_image = "community.wave.seqera.io/library/add_ref_seqs_biostrings:18ac1e5b6fdf043b"
        String out_bed = "ref_bed_with_seqs.bed"
    }

    command <<<
        export TMPDIR=tmp
        set -euxo pipefail

        export PATH="$(Rscript -e 'cat(system.file("exec", package = "PGEcore"))'):${PATH}"

        add_ref_seqs_with_full_genome_ref_fasta \
            --genome_fasta ~{genome} \
            --ref_bed ~{ref_bed} \
            --output ~{out_bed}
    >>>

    output {
        File add_ref_seq_to_ref_bed_table_output = "~{out_bed}"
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
