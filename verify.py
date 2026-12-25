"""Verify the annotation snapshot offline. Requires Python 3.9+."""
import csv
import gzip
import hashlib
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent

def check(ok, message):
    if not ok:
        raise ValueError(message)

def sha256(path):
    digest = hashlib.sha256()
    with path.open('rb') as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b''):
            digest.update(block)
    return digest.hexdigest()

def verify(row, software, deep):
    slug = row['species']
    folder = ROOT / slug
    meta = json.loads((folder / 'metadata.json').read_text(encoding='utf-8'))
    ann = meta['annotation']
    path = folder / ann['file']
    check(path.name == slug + '.eviann.gff.gz' and path.parent == folder, slug + ' path')
    check(meta['organism']['name'].replace(' ', '_') == slug, slug + ' name')
    check(str(meta['organism']['taxid']) == row['taxid'], slug + ' taxid')
    check(path.stat().st_size == ann['bytes'] == int(row['bytes']), slug + ' size')
    check(sha256(path) == ann['sha256'] == row['sha256'], slug + ' SHA-256')
    run = meta['run']
    check(run['eviann_commit'] == software['eviann']['commit'], slug + ' EviAnn')
    check((folder / run['software']).resolve() == ROOT / 'software/versions.json', slug + ' software')
    check(str(run['threads'] or '') == row['threads'], slug + ' thread count')
    data = meta['inputs']
    check(data['genome']['assembly'] == row['assembly'], slug + ' genome')
    for group, key, id_key, count in [('rna','runs','run','rna_runs'),
                                       ('proteins','assemblies','assembly','protein_assemblies')]:
        entries = data[group][key]
        ids = {item[id_key] for item in entries}
        check(len(ids) == len(entries) == int(row[count]) > 0, slug + ' ' + group)
        check(ids.isdisjoint(data[group]['selected_but_not_used']), slug + ' selection')
        check(all(item[id_key] in item['download'] for item in entries), slug + ' source')
    with gzip.open(path, 'rb') as handle:
        check(handle.readline().strip() == b'##gff-version 3', slug + ' GFF header')
        if deep:
            genes = 0
            for line in handle:
                if line.startswith(b'#') or not line.strip():
                    continue
                fields = line.split(b'\t')
                check(len(fields) == 9, slug + ' GFF column count')
                genes += fields[2] == b'gene'
            check(genes > 0, slug + ' no genes')
    return path

def main():
    with (ROOT / 'index.tsv').open(encoding='utf8') as handle:
        rows = list(csv.DictReader(handle, delimiter='\t'))
    versions = json.loads((ROOT / 'software/versions.json').read_text())
    expected = {verify(row, versions, '--deep' in sys.argv) for row in rows}
    check(len(rows) == len(expected) > 0, 'Empty index or repeated species')
    check(expected == set(ROOT.glob('*/*.gff.gz')), 'Unindexed GFF')
    check({p.parent for p in expected} == {p.parent for p in ROOT.glob('*/metadata.json')}, 'Unindexed metadata')
    print('Verified', len(rows), 'annotations,', sum(p.stat().st_size for p in expected), 'bytes')

if __name__ == '__main__':
    main()
