version 1.0

# Inlined copy of bin/export_analysis_snapshot.py.
# Skipped by the workflow unless a Terra workspace name is provided.
task export_analysis_snapshot {
  input {
    String workspace_name
    String workspace_namespace
    File call_table
    String entity_type = "specimen"
    String docker_image = "python:3.12-slim"
  }

  Int disk_size_gb = ceil(size(call_table, "GB") * 2) + 20

  command <<<
    set -euo pipefail
    python3 - \
      --workspace-name ~{workspace_name} \
      --workspace-namespace ~{workspace_namespace} \
      --entity-type ~{entity_type} \
      --call-table ~{call_table} \
      --specimen-out specimen_table.tsv \
      --snapshot-name-out call_table_snapshot.name << 'PY'
#!/usr/bin/env python3

"""Export a Terra specimen table and snapshot the input call table.

Runs only on Terra. The instance metadata server supplies the pet-account
token. The specimen table is read with the FireCloud entity TSV endpoint and
is not modified. The call table is copied to a new file so the analysis set
keeps the bytes this run used.
"""

import argparse
import json
import shutil
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path
from typing import Sequence


API_ROOT = "https://api.firecloud.org"
METADATA_TOKEN_URL = (
    "http://metadata.google.internal/computeMetadata/v1/instance/service-accounts/default/token"
)


def die(message: str) -> None:
    print(message, file=sys.stderr)
    sys.exit(1)


def parse_args(argv: Sequence[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Export the Terra specimen table and snapshot the call table."
    )
    parser.add_argument("--workspace-name", required=True)
    parser.add_argument("--workspace-namespace", required=True)
    parser.add_argument("--entity-type", default="specimen")
    parser.add_argument("--call-table", required=True)
    parser.add_argument("--specimen-out", default="specimen_table.tsv")
    parser.add_argument("--snapshot-name-out", default="call_table_snapshot.name")
    return parser.parse_args(argv)


def export_url(namespace: str, workspace: str, entity_type: str) -> str:
    namespace = namespace.strip()
    workspace = workspace.strip()
    entity_type = entity_type.strip()
    if not namespace or not workspace or not entity_type:
        die(
            "Error: workspace_name, workspace_namespace, and the entity type "
            "must all be non-blank."
        )
    quoted_namespace = urllib.parse.quote(namespace, safe="")
    quoted_workspace = urllib.parse.quote(workspace, safe="")
    quoted_entity = urllib.parse.quote(entity_type, safe="")
    return (
        API_ROOT
        + "/api/workspaces/"
        + quoted_namespace
        + "/"
        + quoted_workspace
        + "/entities/"
        + quoted_entity
        + "/tsv"
    )


def snapshot_filename(call_table_path: str) -> str:
    name = "call_table_snapshot"
    for suffix in Path(call_table_path).suffixes:
        if not (suffix.startswith(".") and suffix[1:].isalnum()):
            return "call_table_snapshot"
        name += suffix
    return name


def specimen_table_error(body: bytes) -> str:
    if not body or not body.strip():
        return "Error: Terra returned an empty specimen table."
    stripped = body.lstrip()
    if stripped[:1] in (b"{", b"[", b"<"):
        preview = stripped[:500].decode("utf-8", "replace")
        return "Error: Terra specimen export was not a TSV.\n" + preview
    return ""


def access_token() -> str:
    request = urllib.request.Request(
        METADATA_TOKEN_URL,
        headers={"Metadata-Flavor": "Google"},
    )
    try:
        with urllib.request.urlopen(request, timeout=15) as response:
            payload = json.load(response)
    except urllib.error.URLError as exc:
        die(
            "Error: could not read a Terra access token from the instance "
            "metadata server. This export runs on Terra only. Details: "
            + str(exc.reason)
        )
    except json.JSONDecodeError:
        die("Error: Terra metadata server returned a token response that was not JSON.")
    token = payload.get("access_token") if isinstance(payload, dict) else None
    if not token:
        die("Error: Terra metadata server did not return an access token.")
    return str(token)


def download_specimen_table(url: str, token: str, dest: str) -> None:
    request = urllib.request.Request(
        url,
        headers={
            "Authorization": "Bearer " + token,
            "Accept": "text/plain, text/tab-separated-values",
        },
    )
    try:
        with urllib.request.urlopen(request, timeout=180) as response:
            body = response.read()
    except urllib.error.HTTPError as exc:
        detail = exc.read().decode("utf-8", "replace")[:2000]
        die("Error: specimen table export failed (" + str(exc.code) + ").\n" + detail)
    except urllib.error.URLError as exc:
        die(
            "Error: could not reach the Terra API to export the specimen table. "
            "Details: " + str(exc.reason)
        )
    message = specimen_table_error(body)
    if message:
        die(message)
    with open(dest, "wb") as handle:
        handle.write(body)


def copy_call_table(source: str, dest: str) -> None:
    if not Path(source).is_file():
        die("Error: input call table was not found: " + source)
    shutil.copyfile(source, dest)
    if Path(source).stat().st_size != Path(dest).stat().st_size:
        die("Error: call table snapshot size does not match the input call table.")


def main(argv: Sequence[str]) -> None:
    args = parse_args(argv)
    url = export_url(args.workspace_namespace, args.workspace_name, args.entity_type)
    token = access_token()
    download_specimen_table(url, token, args.specimen_out)
    snapshot_name = snapshot_filename(args.call_table)
    copy_call_table(args.call_table, snapshot_name)
    with open(args.snapshot_name_out, "w", encoding="utf-8", newline="\n") as handle:
        handle.write(snapshot_name + "\n")
    print("Exported specimen table to " + args.specimen_out)
    print("Snapshotted call table to " + snapshot_name)


if __name__ == "__main__":
    main(sys.argv[1:])
PY
  >>>

  output {
    File specimen_table = "specimen_table.tsv"
    File call_table_snapshot = sub(read_string("call_table_snapshot.name"), "\\s+$", "")
  }

  runtime {
    cpu: 1
    memory: "2 GiB"
    disks: "local-disk " + disk_size_gb + " HDD"
    preemptible: 2
    maxRetries: 1
    docker: docker_image
  }
}
