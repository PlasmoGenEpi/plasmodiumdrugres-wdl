version 1.0

# Inlined copy of bin/specimen_metadata_to_population_assignment.py.
# A public Python image is used so this task does not need a new helper-image tag.
task build_population_assignment {
  input {
    File specimen_metadata
    String population_fields
    String separator = "_"
    String docker_image = "python:3.12-slim"
  }

  command <<<
    set -euo pipefail
    python3 - \
      --specimen-metadata ~{specimen_metadata} \
      --fields ~{population_fields} \
      --separator ~{separator} \
      --output population_assignment.tsv << 'PY'
#!/usr/bin/env python3

"""Build a population_assignment TSV from a specimen-metadata table.

The output matches the nf-core/plasmodiumdrugres population_assignment schema:
specimen_name and population. Requested metadata columns are joined with the
separator into the population label. A blank value in any requested column
stops the run and names the specimens, instead of inventing a population.

The specimen id is taken from the first of these columns that exists:
specimen_name, specimen_id, entity:specimen_id. The written id column is
always specimen_name, so the table joins to an allele table.
"""

import argparse
import csv
import sys
from typing import Dict, List, Sequence, Tuple


ID_COLUMNS = ("specimen_name", "specimen_id", "entity:specimen_id")


def die(message: str) -> None:
    print(message, file=sys.stderr)
    sys.exit(1)


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Build population_assignment from specimen metadata."
    )
    parser.add_argument("--specimen-metadata", required=True)
    parser.add_argument(
        "--fields",
        required=True,
        help="Comma-separated metadata columns to join into the population label.",
    )
    parser.add_argument("--separator", default="_")
    parser.add_argument("--output", default="population_assignment.tsv")
    return parser.parse_args(argv)


def parse_fields(fields_arg: str) -> List[str]:
    fields = [part.strip() for part in fields_arg.split(",")]
    fields = [part for part in fields if part]
    if not fields:
        die("Error: population_fields did not name any columns.")
    duplicates = sorted({name for name in fields if fields.count(name) > 1})
    if duplicates:
        die(
            "Error: population_fields names column(s) more than once: "
            + ", ".join(duplicates)
        )
    return fields


def read_metadata(path: str) -> Tuple[List[str], List[Tuple[int, Dict[str, str]]]]:
    try:
        handle = open(path, newline="", encoding="utf-8-sig")
    except FileNotFoundError as exc:
        die(f"Error: {exc}")
    with handle:
        reader = csv.reader(handle, delimiter="\t")
        try:
            header = next(reader)
        except StopIteration:
            die("Error: specimen metadata is empty.")
        header = [cell.strip() for cell in header]
        if not any(header):
            die("Error: specimen metadata is missing a header row.")
        if any(not cell for cell in header):
            die("Error: specimen metadata header has an empty column name.")
        if len(header) != len(set(header)):
            die("Error: specimen metadata header has duplicate column names.")
        if len(header) == 1 and "," in header[0]:
            die(
                "Error: specimen metadata must be tab-separated. "
                "The header looks comma-separated."
            )
        rows: List[Tuple[int, Dict[str, str]]] = []
        for line_no, parts in enumerate(reader, start=1):
            if not parts or all(not cell.strip() for cell in parts):
                continue
            if len(parts) > len(header):
                die(
                    "Error: specimen metadata data row "
                    f"{line_no} has more columns than the header."
                )
            if len(parts) < len(header):
                parts = parts + [""] * (len(header) - len(parts))
            rows.append(
                (
                    line_no,
                    {header[i]: parts[i].strip() for i in range(len(header))},
                )
            )
    if not rows:
        die("Error: specimen metadata has no specimen rows.")
    return header, rows


def choose_id_column(header: Sequence[str]) -> str:
    for candidate in ID_COLUMNS:
        if candidate in header:
            return candidate
    die(
        "Error: specimen metadata must contain an id column named "
        "specimen_name, specimen_id, or entity:specimen_id. Header: "
        + ", ".join(header)
    )
    return ""


def reject_illegal_characters(specimen: str, column: str, value: str) -> None:
    if "\t" in value or "\n" in value or "\r" in value:
        die(
            "Error: specimen "
            f"{specimen or '<blank>'} column {column} contains a tab or newline."
        )


def build_rows(
    rows: Sequence[Tuple[int, Dict[str, str]]],
    id_column: str,
    fields: Sequence[str],
    separator: str,
) -> List[List[str]]:
    blank_ids = [str(line_no) for line_no, row in rows if row[id_column] == ""]
    if blank_ids:
        shown = ", ".join(blank_ids[:50])
        extra = ""
        if len(blank_ids) > 50:
            extra = f" (and {len(blank_ids) - 50} more)"
        die(
            "Error: specimen metadata has a blank specimen id on data row(s): "
            f"{shown}{extra}."
        )

    seen = set()
    duplicates = set()
    for _, row in rows:
        specimen = row[id_column]
        if specimen in seen:
            duplicates.add(specimen)
        seen.add(specimen)
    if duplicates:
        die(
            "Error: specimen metadata has duplicate specimen ids: "
            + ", ".join(sorted(duplicates))
        )

    blanks: List[str] = []
    kept: List[List[str]] = []
    for _, row in rows:
        specimen = row[id_column]
        reject_illegal_characters(specimen, id_column, specimen)
        missing = []
        values = []
        for field in fields:
            value = row[field]
            reject_illegal_characters(specimen, field, value)
            if value == "":
                missing.append(field)
            values.append(value)
        if missing:
            blanks.append(f"{specimen}\t{','.join(missing)}")
            continue
        kept.append([specimen, separator.join(values)])
    if blanks:
        blanks.sort()
        die(
            "Error: requested population column(s) are blank for "
            f"{len(blanks)} specimen(s). No population_assignment was written.\n"
            "specimen_name\tblank_fields\n" + "\n".join(blanks)
        )
    return kept


def main(argv: Sequence[str]) -> None:
    args = parse_args(argv)
    fields = parse_fields(args.fields)
    header, rows = read_metadata(args.specimen_metadata)
    missing = [field for field in fields if field not in header]
    if missing:
        die(
            "Error: specimen metadata is missing requested population field(s): "
            + ", ".join(missing)
            + ". Header: "
            + ", ".join(header)
        )
    id_column = choose_id_column(header)
    kept = build_rows(rows, id_column, fields, args.separator)
    with open(args.output, "w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(
            handle, delimiter="\t", lineterminator="\n", quoting=csv.QUOTE_MINIMAL
        )
        writer.writerow(["specimen_name", "population"])
        writer.writerows(kept)
    print(f"Wrote {len(kept)} specimens to {args.output}")


if __name__ == "__main__":
    main(sys.argv[1:])
PY
  >>>

  output {
    File population_assignment = "population_assignment.tsv"
  }

  runtime {
    cpu: 1
    memory: "2 GiB"
    disks: "local-disk 10 HDD"
    preemptible: 3
    maxRetries: 1
    docker: docker_image
  }
}
