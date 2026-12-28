"""Generate an original two-room binary WAD. No downloaded data required."""
from pathlib import Path
import struct
import subprocess
import sys
import tempfile

exe = Path(sys.argv[1]).resolve()

def packed(fmt, *args):
    return struct.pack('<' + fmt, *args)

def archive(lumps):
    data = b''
    directory = b''
    for name, payload in lumps:
        directory += packed('II8s', 12 + len(data), len(payload), name.encode())
        data += payload
    return packed('4sII', b'IWAD', len(lumps), 12 + len(data)) + data + directory

def two_rooms():
    # Coordinates in map units, Y up. Sector zero is left of the partition.
    verts = [(0,0),(256,0),(512,0),(512,-256),(256,-256),(0,-256)]
    edges = [(0,1,0),(1,2,1),(2,3,1),(3,4,1),(4,5,0),(5,0,0),(1,4,0)]
    vertices = b''.join(packed('hh',*p) for p in verts)
    lines = b''.join(packed('7H',a,b,4 if i==6 else 1,11 if i==2 else 0,0,z,1 if i==6 else 65535)
                     for i,(a,b,z) in enumerate(edges))
    sides = b''.join(packed('hh8s8s8sH',0,0,b'-',b'-',b'SLAB',s) for s in (0,1))
    sectors = b''.join(packed('hh8s8shhh',low,128,b'TILE',b'F_SKY1',200,0,0) for low in (0,12))
    segs = b''.join(packed('6H',i,i+1,0,i,0,0) for i in (0,1))
    subsectors = packed('4H',1,0,1,1)
    nodes = packed('4h16xHH',256,0,0,-256,0x8000,0x8001)
    things = packed('5h',128,-128,0,1,7)
    col = bytes([0,64,0]+[160]*64+[0,255])
    patch = packed('4H',64,64,0,0)+b''.join(packed('I',264+i*len(col)) for i in range(64))+col*64
    texture = packed('II8sIHHIH5H',1,8,b'SLAB',0,64,64,0,1,0,0,0,0,0)
    return [('PNAMES',packed('I8s',1,b'PATCH')),('PATCH',patch),('TEXTURE1',texture),
            ('TILE',bytes([176])*4096),('tile',bytes([112])*4096),
            ('MAP01',b''),('THINGS',things),('LINEDEFS',lines),('SIDEDEFS',sides),
            ('VERTEXES',vertices),('SEGS',segs),('SSECTORS',subsectors),
            ('NODES',nodes),('SECTORS',sectors),('REJECT',b''),('BLOCKMAP',b'')]

def run(args, success=True):
    p = subprocess.run([exe, *args],capture_output=True,timeout=12)
    logs = (p.stdout+p.stderr).decode(errors='replace')
    assert p.returncode==(0 if success else 1), (args, p.returncode, logs[:800])
    assert 'Sanitizer' not in logs and 'runtime error:' not in logs, logs
    return logs

with tempfile.TemporaryDirectory() as tmp:
    folder = Path(tmp)
    path = folder / 'test.wad'
    data = two_rooms()
    raw = archive(data)
    path.write_bytes(raw)
    args = ['--wad',str(path),'--map','map01']
    report = run(args+['--shots',str(folder)])
    assert '2 WAD materials / 1 nodes' in report, report
    def pixel(x,y):
        rgb = (folder/'start.ppm').read_bytes().split(b'\n',3)[3]
        pos = (480*y+x)*3
        return rgb[pos:pos+3]
    # The last case-insensitive TILE wins (green), the wall patch is yellow.
    r,g,b = pixel(170,220)
    assert g>r and g>b, (r,g,b)
    r,g,b = pixel(200,121)
    assert r>b and g>b, (r,g,b)
    # A cycle must be rejected in favor of the geometric fallback.
    bad_nodes = [(k, v[:-4]+bytes(4) if k=='NODES' else v) for k,v in data]
    path.write_bytes(archive(bad_nodes))
    assert '/ 0 nodes' in run(args+['--inspect'])
    invalid = [raw[:4],raw[:14],raw[:-1],b'PWAD'+bytes([255])*8]
    for lump in ('LINEDEFS','SIDEDEFS','THINGS','VERTEXES','SECTORS'):
        invalid.append(archive([(k,v[:-1] if k==lump else v) for k,v in data]))
    invalid.append(archive([(k,b'\xff\xff'+v[2:] if k=='LINEDEFS' else v) for k,v in data]))
    for content in invalid:
        path.write_bytes(content)
        run(args+['--inspect'],False)
    print(f'PASS: IWAD, BSP, texture posts, duplicate flats, cyclic tree fallback, {len(invalid)} malformed WADs')
