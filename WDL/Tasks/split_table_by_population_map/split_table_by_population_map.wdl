version 1.0

task split_table_by_population_map {
  input {
    File input_table
    File population_map
    String docker_image = "community.wave.seqera.io/library/r_tidyverse:7733a7ba430c76e1"
    # nf-core/plasmodiumdrugres bin/ directory (raw GitHub URL at a pinned commit)
    String bin_url
    File split_script = "~{bin_url}/split_table_by_population_map.R"
    String split_col = "population_index"
    String identifier_col = "specimen_name"
    String output_stub
    # When set, the split must produce exactly these populations (keeps scattered arrays aligned)
    Array[String]? expected_population_indices
  }

  Array[String] expected = select_first([expected_population_indices, []])

  command <<<
    set -euxo pipefail

    Rscript ~{split_script} \
      --input_table_fnp ~{input_table} \
      --population_map ~{population_map} \
      --split_col ~{split_col} \
      --identifier_col ~{identifier_col} \
      --output_directory . \
      --output_stub ~{output_stub}

    # Cromwell/Terra reliably delocalizes glob()-discovered outputs; read_lines() manifests
    # can register File paths in metadata without uploading the underlying files to GCS.
    shopt -s nullglob
    split_files=( *~{output_stub} )
    if [ "${#split_files[@]}" -eq 0 ]; then
      echo "ERROR: split_table_by_population_map produced no *~{output_stub} files in $(pwd)" >&2
      ls -la >&2
      exit 1
    fi
    printf '%s\n' "${split_files[@]}" | sort > split_files.txt
    sed "s/~{output_stub}$//" split_files.txt > population_indices.txt

    if [ "~{defined(expected_population_indices)}" = "true" ]; then
      printf '%s\n' ~{sep=' ' expected} | sort > expected_population_indices.txt
      if ! cmp -s expected_population_indices.txt population_indices.txt; then
        echo "ERROR: populations in ~{input_table} differ from those in the amino acid calls" >&2
        diff expected_population_indices.txt population_indices.txt >&2 || true
        exit 1
      fi
    fi

    # Always emit the report so it can be a non-optional output; empty means every specimen was assigned.
    touch unassigned_specimens.txt
  >>>

  output {
    # glob() must match the same sorted basename set as population_indices (Cromwell sorts glob results).
    Array[File] per_pop_tables = glob("*~{output_stub}")
    Array[String] population_indices = read_lines("population_indices.txt")
    File unassigned_specimens = "unassigned_specimens.txt"
    Int n_unassigned = length(read_lines("unassigned_specimens.txt"))
  }

  runtime {
    cpu: 1
    memory: "4 GiB"
    disks: "local-disk 20 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
