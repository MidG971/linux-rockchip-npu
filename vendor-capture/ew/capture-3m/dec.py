import struct, sys, re
d = sys.argv[1]
bos = []
for l in open(f'{d}/meta.txt'):
    m = re.match(r'bo idx=(\d+) handle=\d+ dma=(0x[0-9a-f]+) .* size=(\d+)', l)
    if m: bos.append((int(m[1]), int(m[2],16), int(m[3])))
data = {i: open(f'{d}/bo{i:02d}.bin','rb').read() for i,_,_ in bos}
def where(a):
    for i,base,sz in bos:
        if base <= a < base+sz: return f'bo{i}+0x{a-base:x}'
    return None
def read(a, n):
    for i,base,sz in bos:
        if base <= a < base+sz: return data[i][a-base:a-base+n]
t = data[0]
tasks = []
for k in range(int(sys.argv[2]) if len(sys.argv)>2 else 9):
    f = struct.unpack_from('<IIIIIIIIQ', t, k*40)
    tasks.append(f)
    print(f'task{k}: flags={f[0]:#x} op_idx={f[1]} enable={f[2]:#x} int_mask={f[3]:#x} amount={f[6]} regcmd={f[8]:#x} ({where(f[8])})')
for k,f in enumerate(tasks):
    raw = read(f[8], f[6]*8)
    if not raw: continue
    print(f'== task{k} enable={f[2]:#x}')
    for j in range(f[6]):
        w = struct.unpack_from('<Q', raw, j*8)[0]
        tgt, val, reg = w>>48, (w>>16)&0xffffffff, w&0xffff
        loc = where(val) if val >= 0xfff00000 else None
        if loc or (reg in (0x4004,0x5004,0x4008,0x5008,0x0008,0x0010,0x0014) ) or (tgt in (0x1001,0x2001) and reg in (0x400c,0x407c,0x4080,0x4084,0x40ac,0x40b0,0x40b4,0x501c,0x5034,0x5040,0x5044,0x5048,0x504c)):
            print(f'   {tgt:04x} {reg:04x} = {val:08x}' + (f'   <- {loc}' if loc else ''))
