# EviAnn-db

GFF3 gene annotations for [84 species](index.tsv), all produced with the same version of [EviAnn](https://github.com/alekseyzimin/eviann) (recorded in [versions.json](versions.json)).

## Download

Each species has its own directory:

- `data/<Species>/<Species>.eviann.gff.gz`: the annotation
- `data/<Species>/metadata.json`: the genome assembly, RNA-seq runs and protein sources used

[index.tsv](index.tsv) lists all species with their assemblies and checksums. To fetch one without cloning, open the file on GitHub and click **Download raw file**.

## Notes

- Each annotation belongs to one genome assembly. Use the assembly listed in [index.tsv](index.tsv); coordinates will not match other versions.
- Some runs reported errors but still finished. Those species are listed in [quality.tsv](quality.tsv).

