#!/usr/bin/env python3
"""
Create a SpliceAI-style annotation file from a GFF3 or GTF file.

Only CDS feature rows are used. Coordinates in GFF/GTF are 1-based inclusive;
SpliceAI's annotation file stores start positions as 0-based and end positions
as 1-based inclusive, matching the bundled grch37/grch38 annotation files.

Usage examples:
python create_spliceai_annonation_from_gff.py input.gff output.txt
python create_spliceai_annonation_from_gff.py ref/snake/genomic.gff spliceai/annotations/rThaEle1.pri.txt
"""

import argparse
import csv
import re
import sys
from collections import OrderedDict
from dataclasses import dataclass, field
from pathlib import Path
from urllib.parse import unquote


HEADER = "#NAME\tCHROM\tSTRAND\tTX_START\tTX_END\tEXON_START\tEXON_END\n"


@dataclass
class CdsRecord:
    name: str
    chrom: str
    strand: str
    intervals: set[tuple[int, int]] = field(default_factory=set)

    def add_interval(self, start_1based: int, end_1based: int) -> None:
        self.intervals.add((start_1based, end_1based))

    @property
    def tx_start(self) -> int:
        return min(start for start, _ in self.intervals) - 1

    @property
    def tx_end(self) -> int:
        return max(end for _, end in self.intervals)

    def spliceai_row(self) -> list[str]:
        intervals = sorted(self.intervals)
        exon_starts = "".join(f"{start - 1}," for start, _ in intervals)
        exon_ends = "".join(f"{end}," for _, end in intervals)
        return [
            self.name,
            self.chrom,
            self.strand,
            str(self.tx_start),
            str(self.tx_end),
            exon_starts,
            exon_ends,
        ]


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Create a SpliceAI annotation file from CDS rows in a GFF3 or GTF."
    )
    parser.add_argument("annotation", help="Input GFF3/GFF or GTF file.")
    parser.add_argument("output", help="Output SpliceAI annotation .txt file.")
    return parser.parse_args()


def detect_format(path: Path) -> str:
    suffixes = "".join(path.suffixes).lower()
    if ".gtf" in suffixes:
        return "gtf"
    return "gff"


def parse_gff_attributes(raw_attributes: str) -> dict[str, str]:
    attributes = {}
    for item in raw_attributes.strip().split(";"):
        if not item:
            continue
        if "=" not in item:
            continue
        key, value = item.split("=", 1)
        attributes[key] = unquote(value)
    return attributes


def parse_gtf_attributes(raw_attributes: str) -> dict[str, str]:
    attributes = {}
    for key, value in re.findall(r'(\S+)\s+"([^"]*)"', raw_attributes):
        attributes[key] = value
    return attributes


def parse_attributes(raw_attributes: str, annotation_format: str) -> dict[str, str]:
    if annotation_format == "gtf":
        return parse_gtf_attributes(raw_attributes)
    return parse_gff_attributes(raw_attributes)


def first_attribute(attributes: dict[str, str], names: tuple[str, ...]) -> str | None:
    for name in names:
        value = attributes.get(name)
        if value:
            return value
    return None


def record_key(attributes: dict[str, str], annotation_format: str) -> str | None:
    if annotation_format == "gtf":
        return first_attribute(attributes, ("gene_id", "gene_name", "gene", "transcript_id"))

    return first_attribute(attributes, ("gene", "gene_id", "Name", "ID", "Parent", "transcript_id"))


def display_name(attributes: dict[str, str], fallback: str) -> str:
    return first_attribute(
        attributes,
        ("gene_name", "gene", "Name", "gene_id", "transcript_id", "protein_id"),
    ) or fallback


def read_cds_records(path: Path) -> OrderedDict[str, CdsRecord]:
    annotation_format = detect_format(path)
    records: OrderedDict[str, CdsRecord] = OrderedDict()
    skipped_without_key = 0

    with path.open(newline="") as handle:
        reader = csv.reader(handle, delimiter="\t")
        for line_number, fields in enumerate(reader, start=1):
            # skip scaffolds and contigs
            if not fields or fields[0].startswith("#") or fields[0].startswith("NW_") or fields[0].startswith("NT_"):
                continue
            if len(fields) != 9:
                raise ValueError(f"Line {line_number} does not have 9 tab-delimited fields.")
            if fields[2] != "CDS":
                continue

            try:
                start = int(fields[3])
                end = int(fields[4])
            except ValueError as exc:
                raise ValueError(f"Line {line_number} has non-integer coordinates.") from exc

            attributes = parse_attributes(fields[8], annotation_format)
            key = record_key(attributes, annotation_format)
            if not key:
                skipped_without_key += 1
                continue

            chrom = fields[0]
            if key in records and (chrom == "chrY" or chrom == "Y" or chrom.startswith("NC_000024")):
                continue
            if key not in records:
                records[key] = CdsRecord(
                    name=display_name(attributes, key),
                    chrom=chrom,
                    strand=fields[6],
                )
            record = records[key]
            if record.chrom != chrom:
                raise ValueError(
                    f"Chromosome on {line_number} conflicts with earlier CDS rows for {key}. {record.chrom} != {chrom}"
                )
            if record.strand != fields[6]:
                raise ValueError(
                    f"Strand on {line_number} conflicts with earlier CDS rows for {key}."
                )
            record.add_interval(start, end)

    if skipped_without_key:
        print(
            f"Warning: skipped {skipped_without_key} CDS rows without a usable ID/Parent.",
            file=sys.stderr,
        )
    return records


def write_spliceai_annotation(records: OrderedDict[str, CdsRecord], output_path: Path) -> None:
    with output_path.open("w", newline="") as handle:
        handle.write(HEADER)
        writer = csv.writer(handle, delimiter="\t", lineterminator="\n")
        for record in records.values():
            if record.intervals:
                writer.writerow(record.spliceai_row())


def main() -> int:
    args = parse_args()
    records = read_cds_records(Path(args.annotation))
    write_spliceai_annotation(records, Path(args.output))
    print(f"Wrote {len(records)} SpliceAI annotation rows to {args.output}", file=sys.stderr)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
