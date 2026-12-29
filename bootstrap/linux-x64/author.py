"""Optional audit utility. Reuse the Stage 0 translator and replace the OS adapter."""
from pathlib import Path
from hashlib import sha256
from struct import pack
from capstone import Cs, CS_ARCH_X86, CS_MODE_64

root = Path(__file__).parent
base = 0x400000
image = bytearray.fromhex((root.parent / 'seed.hex').read_text())
assert len(image) == 33280
image[:1024] = bytes(1024)
regions = []

def put(offset, data):
    image[offset:offset+len(data)] = data

def code(offset, title, raw):
    data = bytes.fromhex(raw)
    put(offset, data)
    regions.append((offset, offset+len(data), title))

def replace(before, after):
    old, new = map(bytes.fromhex, (before, after))
    assert image.count(old) == 1 and len(new) <= len(old)
    put(image.index(old),new.ljust(len(old),b'\x90'))

put(0, pack('<16sHHIQQQIHHHHHH',b'\x7fELF\x02\x01\x01',2,62,1,
            base+768,64,0,0,64,56,3,0,0,0))
for i,fields in enumerate([
    (1,5,0,base,base,len(image),len(image),4096),
    (1,6,0,0x410000,0x410000,0,0x100000,4096),
    (0x6474e551,6,0,0,0,0,0,16)
]):
    put(64+56*i,pack('<II6Q',*fields))

# The internal stream call registers stay live across syscalls.
init = 'bb00004200 be40034000 bf80034000 41bca0034000'
delta = 5120-(768+len(bytes.fromhex(init))+5)
code(768,'Entry, run main, exit',init+' e8'+pack('<i',delta).hex()+' 89c7 b83c000000 0f05')
code(0x340,'Read one byte or return EOF',
     '56 57 6a00 31c0 31ff 4889e6 ba01000000 0f05 83f801 58 7405 b8ffffffff 5f 5e c3')
code(0x380,'Standard output','56 57 50 bf01000000 eb36')
code(0x3a0,'Standard error','56 57 50 bf02000000 eb16')
code(0x3c0,'Write one byte or exit with status 2',
     '4889e6 ba01000000 b801000000 0f05 83f801 740c bf02000000 b83c000000 0f05 58 5f 5e c3')
# ELF maps file offsets directly. Keep all translator branch offsets unchanged.
replace('81c200124000','81c200044000')
replace('4489e8 3dd0020000 720c 3df8020000 7305 2da0000000 3d00020000 7205 05000e0000',
        '4489e8')
replace('4883e4f0 4883ec20 b901000000 ff1425e8104000',
        'bf01000000 b83c000000 0f05')
slot = 1024+126*32
read = bytes.fromhex('58 25ff1f0000 0fb68000004000 50')
put(slot,bytes([len(read),1,1])+read.ljust(29,b'\0'))
for i in range(128):
    pos = 1024+32*i
    if image[pos]:
        extra = {'0':4,'a':1,'A':1,'@':4,'[':4,'|':4,')':4}.get(chr(i),0)
        regions.append((pos+3,pos+3+image[pos]+extra,'Template '+chr(i)))
end = image.index(bytes.fromhex('bf01000000 b83c000000 0f05'),5120)+12
regions.append((5120,end,'Stage 0 translator'))
md = Cs(CS_ARCH_X86,CS_MODE_64)
lines = []
for start,stop,title in regions:
    lines.append('\n# '+title)
    for ins in md.disasm(bytes(image[start:stop]),base+start):
        lines.append(f'{ins.address-base:04x} {ins.bytes.hex():22} {ins.mnemonic} {ins.op_str}'.rstrip())
    assert ins.address+ins.size == base+stop
(root/'instructions.txt').write_bytes(('\n'.join(lines)+'\n').encode())
(root/'seed.hex').write_bytes(('\n'.join(image[i:i+32].hex() for i in range(0,len(image),32))+'\n').encode())
(root/'seed.sha256').write_bytes((sha256(image).hexdigest()+'  elnovarixc\n').encode())
