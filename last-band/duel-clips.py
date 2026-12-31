"""Split the 448x288 Godot Movie Maker run at exact battle boundaries.

Usage: python3 duel-clips.py /tmp/final /tmp/web/duels
Use --follow to encode completed clips while the recorder is running.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import struct
import subprocess
import tempfile
import time
import wave

ROOT = Path(__file__).resolve().parent
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('run', type=Path)
parser.add_argument('output', type=Path)
parser.add_argument('--follow', action='store_true')
parser.add_argument('--replace', action='store_true', help='Refresh selected recordings in an existing index')
args = parser.parse_args()
roster = json.loads((ROOT / 'game/roster.json').read_text())
out = args.output
(out / 'clips').mkdir(parents=True, exist_ok=True)
FPS = 24
RATE = 48000


def read_bytes(f, count):
    data = f.read(count)
    for _ in range(120 if args.follow else 0):
        if len(data) == count:
            break
        time.sleep(.5)
        data += f.read(count - len(data))
    if len(data) != count:
        raise EOFError(f'Incomplete movie at byte {f.tell()}')
    return data


def chunk(file, tag):
    name, size = struct.unpack('<4sI', read_bytes(file, 8))
    if name != tag or not 0 < size < 1000000:
        raise ValueError(f'Expected Godot MJPEG + PCM at byte {file.tell()}, got {name}')
    return read_bytes(file, size + size % 2)[:size]


def encode(file, row, temp):
    images = bytearray()
    with wave.open(str(temp), 'wb') as wav:
        wav.setparams((2, 2, RATE, 0, 'NONE', ''))
        for frame in row['frames']:
            images.extend(chunk(file, b'00db'))
            sound = chunk(file, b'01wb')
            assert len(sound) == RATE * 4 // FPS
            wav.writeframesraw(sound)
    subprocess.run([
        'ffmpeg', '-y', '-loglevel', 'error', '-threads', '1',
        '-f', 'mjpeg', '-framerate', str(FPS), '-i', '-', '-i', str(temp),
        # Match the replay viewport even when the recorder uses the project resolution.
        '-vf', 'scale=448:288:force_original_aspect_ratio=increase,crop=448:288,setsar=1',
        '-c:v', 'libx264', '-threads', '2', '-crf', '22', '-pix_fmt', 'yuv420p',
        '-preset', 'fast', '-c:a', 'aac', '-ac', '1', '-b:a', '64k',
        '-movflags', '+faststart', str(out / 'clips' / (row['id'] + '.mp4'))
    ], input=images, check=True, timeout=20)


marker = 'const all='
if args.replace:
    existing = (out / 'index.html').read_text().split(marker, 1)[1]
    published, _ = json.JSONDecoder().raw_decode(existing)
    assert len(published) == 510
index = []
with args.run.with_suffix('.avi').open('rb') as movie, tempfile.TemporaryDirectory() as temp:
    header = movie.read(4096)
    assert b'movi00db' in header and b'MJPG' in header
    movie.seek(header.index(b'movi00db') + 4)
    cursor = 0
    while len(index) < 510:
        lines = args.run.with_suffix('.jsonl').read_text().splitlines()
        if len(lines) <= len(index):
            if not args.follow:
                raise ValueError('Expected all 510 battles')
            time.sleep(.8)
            continue
        for line in lines[len(index):]:
            row = json.loads(line)
            key = row['id']
            frames = row['frames']
            assert key in roster and all(r['id'] != key for r in index)
            assert [f[0] for f in frames] == list(range(cursor, cursor + len(frames)))
            cursor += len(frames)
            beats = [next(i for i, f in enumerate(frames) if f[1] == phase)
                     for phase in ['walk', 'strike', 'hit']]
            assert 0 < beats[0] < beats[1] < beats[2] < len(frames)-1
            encode(movie, row, Path(temp) / 'clip.wav')
            version = sha256((out / 'clips' / (key + '.mp4')).read_bytes()).hexdigest()[:12]
            index.append(dict(id=key, name=roster[key]['name'], frames=len(frames),
                              beats=beats, ranged=row['ranged'], counter=row['counter'],
                              damage=row['damage'], version=version))
            if len(index) % 25 == 0:
                print('Encoded', len(index), key, flush=True)
        if args.replace:
            updates = {r['id']: r for r in index}
            assert set(updates) <= {r['id'] for r in published}
            index = [updates.get(r['id'], r) for r in published]
            break
(out / 'index.html').write_text((ROOT / 'duels.html').read_text().replace(
    '/*DUELS*/[]', json.dumps(index, ensure_ascii=False).replace('<', r'\u003c')))
print('Completed', len(index), 'clips,', cursor, 'frames')
