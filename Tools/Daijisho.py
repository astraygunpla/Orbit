"""Rebuild gallery metadata from the same public index as https://daijishou.github.io/Gallery/.
Usage: python3 Tools/Daijisho.py. No artwork is bundled with Orbit.
"""
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from urllib.parse import quote
import json, subprocess, sys, tempfile

ROOT = 'https://raw.githubusercontent.com/TapiocaFox/Daijishou/main/themes/platform_wallpapers_packs/'
DEST = Path(__file__).resolve().parents[1] / 'Art' / 'Gallery.json'

def clean(path):
    return path and all(part not in ('', '.', '..') for part in path.split('/'))

def fetch(path):
    assert clean(path)
    local = cache / (quote(path, safe='') + '.json')
    if not local.exists():
        data = subprocess.check_output(['curl', '-fsSL', '--max-time', '30', '--retry', '2', ROOT + quote(path)])
        json.loads(data)
        local.write_bytes(data)
    return json.loads(local.read_bytes())

def pack(item):
    folder = item['platformWallpapersPackRootPath']
    try:
        info = fetch(folder + '/index.json')
        matches = {}
        for cover in info['wallpaperList']:
            name = cover['filename']
            if not clean(name): continue
            for field in ('matchPlatformUniqueId','matchPlatformShortname'):
                value = cover.get(field)
                if value: matches.setdefault(value.lower(), name)
        if info.get('hasDefaultWallpaper') and clean(info.get('defaultWallpaperFilename')):
            matches['*'] = info['defaultWallpaperFilename']
        return dict(folder=folder, title=item['platformWallpapersPackName'],
                    authors=item['platformWallpapersPackAuthors'] or info['authors'], images=matches)
    except Exception as e:
        print(folder, e, file=sys.stderr)

if __name__ == '__main__':
    with tempfile.TemporaryDirectory() as tmp:
        cache = Path(sys.argv[1]) if len(sys.argv)>1 else Path(tmp)
        entries = [p for p in fetch('index.json')['platformWallpapersPackList'] if not p['platformWallpapersPackIsNSFW']]
        with ThreadPoolExecutor(5) as pool:
            result = list(filter(None,pool.map(pack, entries)))
        print(len(result), 'of',len(entries),'packs')
        if len(result) != len(entries): sys.exit('Incomplete download. Keeping existing index.')
        DEST.write_text(json.dumps(result, ensure_ascii=False, separators=(',',':'))+'\n')
