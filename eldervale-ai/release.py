"""Rebuild the public manifest from the existing allowlist. Never inspect a live profile."""
from pathlib import Path
import sys
import json
import hashlib

here=Path(__file__).resolve().parent
path=here/'release.json'
meta=json.loads(path.read_bytes())
serial=int(sys.argv[1])
if serial<=meta['serial']:
    raise SystemExit('Serial must increase')
for rel in meta['files']:
    src=(here/'src'/rel).resolve()
    if src.suffix!='.lua' or not src.is_relative_to(here/'src'):
        raise SystemExit('Unexpected source')
    data=src.read_bytes()
    if b'\r' in data:
        raise SystemExit('LF line endings required')
    meta['files'][rel]=hashlib.sha256(data).hexdigest()
meta['serial']=serial
path.write_bytes((json.dumps(meta,indent=2,sort_keys=True)+'\n').encode('ascii'))
