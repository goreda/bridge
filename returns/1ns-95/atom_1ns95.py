# atom_1ns95.py: mov atom walk of the alac m4a, printing the elst entry and the mvhd timescale.
import struct, os
def atoms(f, end, depth):
    while f.tell() < end:
        h = f.read(8)
        if len(h) < 8: break
        size, typ = struct.unpack('>I4s', h); typ = typ.decode('latin1'); hdr = 8
        if size == 1:
            size = struct.unpack('>Q', f.read(8))[0]; hdr = 16
        elif size == 0:
            size = end - f.tell() + 8
        print('  '*depth + f'{typ} ({size})')
        if typ in ('moov','trak','mdia','minf','stbl','edts','udta'):
            atoms(f, f.tell()+size-hdr, depth+1)
        elif typ == 'elst':
            data = f.read(size-hdr)
            print('  '*(depth+1) + f'elst version {data[0]} entries {struct.unpack(">I", data[4:8])[0]} raw {data.hex()}')
        elif typ == 'mvhd':
            data = f.read(size-hdr)
            print('  '*(depth+1) + f'mvhd version {data[0]} timescale {struct.unpack(">I", data[12:16])[0]}')
        else:
            f.seek(size-hdr, 1)
with open('/tmp/rt95/sine.m4a','rb') as f:
    atoms(f, os.path.getsize('/tmp/rt95/sine.m4a'), 0)
