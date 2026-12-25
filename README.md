# EviAnn-db

Final GFF3 annotations and input provenance for 84 species from the December 2026 EviAnn panel. Start with the [species index](index.tsv). Each row lists the target assembly, numbers of RNA runs and protein source assemblies, compressed size, SHA-256, thread provenance and warning count.

For example, the rice annotation is [Oryza_sativa.eviann.gff.gz](Oryza_sativa/Oryza_sativa.eviann.gff.gz). Its [metadata](Oryza_sativa/metadata.json) identifies assembly GCF_034140825.1, RNA libraries and related species in their input order.

## Using the data

Each species directory contains a gzip-compressed final annotation and a JSON record. Use the exact genome assembly in `inputs.genome`. For human, exclude the sequences in `excluded_sequence_ids` before matching the annotation. The source sequences, alignments and intermediate outputs remain in the original archives.

Run these commands from the repository root with Python 3.9 or later. Both work offline.

```sh
python3 verify.py
python3 verify.py --deep
```

The first checks the index, compressed file hashes, GFF headers and input references. The second also decompresses every file to check the gzip stream, GFF column counts and presence of gene features. These checks establish file integrity. Biological accuracy requires a separate evaluation.

## Metadata

| Field | Meaning |
|---|---|
| `organism` | Target species, taxonomy ID and panel group |
| `annotation` | Final file, byte length, SHA-256 of the gzip file, original checksum entry and summary counts from the run log |
| `run` | EviAnn commit, command template, dependency paths classified at startup, local changes and warnings |
| `inputs.genome` | RefSeq assembly, source links, archived FASTA checksum and any contig exclusions |
| `inputs.rna.runs` | Actual SRA runs, study, sample, tissue, instrument, read pairs and available HISAT2 information |
| `inputs.proteins.assemblies` | Actual protein source assemblies, species and source links, in concatenation order |

The run records use the source package's `runs_ok.tsv` and `accessions.txt`. Lists under `selected_but_not_used` document omissions from the initial selection. The SHA-256 values in the genome and protein records refer to compressed input archives. NCBI download links return datasets whose packaging or annotations may change. For older packages, the final GFF was copied byte for byte from `evidence/genome.fna.pseudo_label.gff.gz`, which explains that name in `checksum_record`.

## Run provenance

The panel used [EviAnn 44df8e5](https://github.com/alekseyzimin/eviann/tree/44df8e51395b1a2763e4fa9392c4ac0c1b092c62). [Software versions](software/versions.json) include the source archive hash and the ufasta binary hash. The two [environment](software/sitedb-eviann.explicit.txt) [snapshots](software/sitedb-aux.explicit.txt) describe a Linux execution host. Local modifications and wrappers varied by run. The dependency check shows what the program found at startup. A resumed run may reuse earlier stages.

The command in each record is reconstructed from the panel runner with an absolute work directory supplied as `W`. The genome and concatenated proteins are uncompressed in their respective subdirectories. Each line of `$W/rna/rna.txt` contains mate 1, mate 2 and the word `fastq`, in the order of the RNA array. The original runs used paired FASTQ files extracted with fasterq-dump. Run EviAnn from `$W/eviann` with the recorded environment settings.

Thread counts come from the last recorded EviAnn start where available. The fallback uses the first BAM's HISAT2 header because the runner forwarded its thread count to HISAT2. This estimate may differ from later restarts. Unknown values are null. These records describe the original executions and do not guarantee byte-identical reruns.

## Quality notes

Check `run.warnings` and `run.changes` before selecting an annotation. Some runs generated a final GFF despite errors in an individual processing stage. The [quality table](quality.tsv) lists the affected records. The effect on accuracy has not been measured. For evaluations, check whether target species or close relatives contributed proteins to other runs.

The [panel wrappers and patches](software/changes/) preserve the local source changes available at export. The two shell wrappers were installed as `hisat2` and `miniprot` on the search path during the panel rollout. The miniprot patches target the long-protein pass. The intron-key patch was used for Capitella teleta. See individual records for exceptions. The recorded package versions describe the installed environment, including tools that a particular run may not have invoked.
