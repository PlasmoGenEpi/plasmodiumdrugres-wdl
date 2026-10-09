version 1.0

import "../Tasks/extract_allele_table/extract_allele_table.wdl" as extract_allele_table_t
import "../Tasks/extract_panel_info_to_bed/extract_panel_info_to_bed.wdl" as extract_panel_info_to_bed_t
import "../Tasks/add_ref_seq_to_ref_bed_table/add_ref_seq_to_ref_bed_table.wdl" as add_ref_seqs_t
import "../Tasks/extract_population_map_from_pmo/extract_population_map_from_pmo.wdl" as extract_population_map_from_pmo_t
import "../Tasks/index_population_assignment/index_population_assignment.wdl" as index_population_assignment_t
import "../Tasks/utils/fail.wdl" as fail_t

workflow pipeline_initialisation {
  input {
    File? pmo
    File? allele_table

    File? panel_info_bed
    File? population_assignment
    String? pmo_population_fields
    String pmo_population_separator = "_"
    String pmo_replicate_libraries = "combine"

    File? targeted_reference
    File? genome_reference

    String docker_image
  }

  Boolean has_pmo = defined(pmo)
  Boolean has_allele_table = defined(allele_table)

  if (has_pmo && has_allele_table) {
    call fail_t.fail as fail_both_pmo_and_allele_table {
      input:
        message = "Invalid inputs: provide exactly one of `pmo` or `allele_table`, not both."
    }
  }

  if (!has_pmo && !has_allele_table) {
    call fail_t.fail as fail_missing_pmo_and_allele_table {
      input:
        message = "Invalid inputs: missing required input. Provide one of `pmo` or `allele_table`."
    }
  }

  if (has_allele_table && !defined(panel_info_bed)) {
    call fail_t.fail as fail_missing_panel_info_bed {
      input:
        message = "Invalid inputs: `panel_info_bed` is required when providing `allele_table`."
    }
  }

  if (pmo_replicate_libraries != "combine" && pmo_replicate_libraries != "max_reads") {
    call fail_t.fail as fail_invalid_replicate_libraries {
      input:
        message = "Invalid inputs: `pmo_replicate_libraries` must be one of ['combine','max_reads']. Provided value: ~{pmo_replicate_libraries}."
    }
  }

  if (has_pmo) {
    call extract_allele_table_t.extract_allele_table as extract_allele_table {
      input:
        pmo = select_first([pmo]),
        replicate_libraries = pmo_replicate_libraries,
        docker_image = docker_image
    }
  }

  # Panel BED: if user provided it, use it; otherwise if PMO provided, derive it.
  if (!defined(panel_info_bed) && has_pmo) {
    # Reference sequences come from the PMO unless a reference FASTA is supplied.
    Boolean has_reference = defined(targeted_reference) || defined(genome_reference)
    call extract_panel_info_to_bed_t.extract_panel_info_to_bed as extract_panel_info_to_bed {
      input:
        pmo = select_first([pmo]),
        docker_image = docker_image,
        add_ref_seqs = !has_reference,
        out = "panel_info.bed"
    }

    # Prefer the targeted reference if both are provided.
    if (defined(targeted_reference)) {
      call add_ref_seqs_t.add_ref_seqs_with_fasta as add_ref_seqs_targeted {
        input:
          ref_bed = extract_panel_info_to_bed.panel_info_bed,
          fasta = select_first([targeted_reference]),
          docker_image = docker_image
      }
    }
    if (!defined(targeted_reference) && defined(genome_reference)) {
      call add_ref_seqs_t.add_ref_seqs_with_genome as add_ref_seqs_genome {
        input:
          ref_bed = extract_panel_info_to_bed.panel_info_bed,
          genome = select_first([genome_reference]),
          docker_image = docker_image
      }
    }
  }

  # Population map from PMO fields if requested and no explicit population_assignment provided.
  if (!defined(population_assignment) && has_pmo && defined(pmo_population_fields)) {
    # Normalize comma-separated to space-separated, mirroring Nextflow behavior.
    String pmo_population_fields_norm = sub(sub(select_first([pmo_population_fields]), "\\s*,\\s*", " "), "^\\s+|\\s+$", "")
    call extract_population_map_from_pmo_t.extract_population_map_from_pmo as extract_population_map_from_pmo {
      input:
        pmo = select_first([pmo]),
        docker_image = docker_image,
        population_fields_space_separated = pmo_population_fields_norm,
        separator = pmo_population_separator
    }
  }

  File? raw_population_assignment = if defined(population_assignment) then population_assignment else extract_population_map_from_pmo.population_map

  # Population labels are replaced by stable internal indices (popidx_###) for splitting, then
  # mapped back to the original labels when merging.
  if (defined(raw_population_assignment)) {
    call index_population_assignment_t.index_population_assignment as index_population_assignment {
      input:
        population_map = select_first([raw_population_assignment]),
        docker_image = docker_image
    }
  }

  # Outputs: make downstream wiring independent of which input mode was chosen.
  output {
    File allele_table_final = select_first([allele_table, extract_allele_table.allele_table_o])

    File panel_info_bed_final = select_first([
      panel_info_bed,
      add_ref_seqs_targeted.add_ref_seq_to_ref_bed_table_output,
      add_ref_seqs_genome.add_ref_seq_to_ref_bed_table_output,
      extract_panel_info_to_bed.panel_info_bed
    ])

    File? population_assignment_final = index_population_assignment.population_map_indexed
    File? population_index_lookup = index_population_assignment.population_index_lookup

    Boolean has_population_assignment = defined(raw_population_assignment)
  }
}
