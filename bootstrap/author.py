"""Optional audit aid. Recovery only needs seed.hex. All code bytes are explicit."""
from struct import pack
from pathlib import Path
from hashlib import sha256
from capstone import Cs,CS_ARCH_X86,CS_MODE_64
def u(n): return pack('<I',n&0xffffffff)
def h(s): return bytes.fromhex(s)
b=bytearray(0x300)
def put(i,x): b[i:i+len(x)]=x
put(0,b'MZ');put(60,u(64))
put(64,b'PE\0\0'+h('6486 0200')+bytes(12)+h('f000 2300'))
o=88
put(o,h('0b02 0100')+u(32768)+u(0)+u(0x100000)+u(0x1100)+u(4096))
put(o+24,pack('<Q',0x400000)+u(4096)+u(512)+u(6)+u(0)+u(6))
put(o+56,u(0x110000)+u(512)+u(0)+h('0300 0001'))
put(o+72,pack('<4Q',0x400000,4096,0x100000,4096)+u(0)+u(16))
put(o+120,u(4096)+u(40))
put(o+208,u(0x10d0)+u(40))
def section(i,name,size,rva,raw,pos,flags):
 put(i,pack('<8s4I12xI',name,size,rva,raw,pos,flags))
section(328,b'.text',61440,4096,32768,512,0x60000020)
section(368,b'.data',0x100000,65536,0,0,0xc0000080)
put(512,u(0x1030)+bytes(8)+u(0x1060)+u(0x10d0))
put(608,b'KERNEL32.dll\0')
for i,name in enumerate([b'GetStdHandle',b'ReadFile',b'WriteFile',b'ExitProcess']):
 put(560+8*i,u(0x1070+i*24));put(626+i*24,name+b'\0')
put(720,b[560:600])
labels={}; refs=[]; regions=[]
def label(name): labels[name]=len(b)
def emit(x): b.extend(h(x) if type(x)==str else x)
def pad(n): assert len(b)<=n,len(b);emit(bytes(n-len(b)))
def j(op,name):
 emit(op);refs.append((len(b),name));emit(u(0))
def api(i): emit('ff1425');emit(u(0x4010d0+8*i))
def region(start,title): regions.append((start,len(b),title))
# Host adapter. Internal ABI: RSI read, RDI write, R12 diagnostic, RBX cells.
emit('4883ec28 bb00004200 be60114000 bf80114000 41bca0114000 41bd4a114000')
j('e8','entry');emit('89c1');label('exit');api(3)
region(768,'Process startup and exit')
for i in range(3):
 start=0x360+32*i;pad(start)
 emit('ba'+['f6','f5','f4'][i]+'ffffff');emit('b9');emit(u(i!=0));j('e9','io')
 region(start,['Read byte','Write byte','Diagnostic byte'][i])
pad(0x3b0)
# More room for I/O by using the free space before read.
label('io')
emit('55 4889e5 4883e4f0 4883ec40 89442430 894c2434 89d1')
api(0)
emit('4889c1 488d542430 41b801000000 4c8d4c2438 488364242000 8364243800 837c243400')
j('0f85','write')
# Move continuation to unused startup gap
j('e9','read')
region(944,'Align stack, preserve byte, resolve stream handle')
pad(1024)
def gap(at,end):
 global b
 saved=b;b=b[:at]
 return saved,end
def restore(pair,title,at):
 global b
 saved,end=pair;assert len(b)<=end,(title,len(b),end);region(at,title)
 saved[at:len(b)]=b[at:];b=saved
g=gap(0x330,0x360)
label('read');api(1);emit('0fb6442430 837c243801 7405 b8ffffffff c9 c3')
restore(g,'Read result or EOF',0x330)
g=gap(0x36f,0x380)
label('write');api(2);emit('85c0 7402 c9 c3 b102');emit('eb');emit(bytes([(labels['exit']-len(b)-1)&255]))
restore(g,'Write result or I/O failure',0x36f)
g=gap(0x34a,0x360)
emit('3dd0020000 720c 3df8020000 7305 2da0000000 c3')
restore(g,'Restore immutable import names',0x34a)
# Templates: length, inputs, outputs, instruction bytes.
templates={}
def t(c,a,d,code):
 x=h(code);assert len(x)<=29
 templates[c]=(a,d,x)
t(':',0,0,'55 31c0 b91a000000 50 e2fd 488dac2450000000')
t(';',1,0,'58 4881c4d0000000 5d c3')
t('0',0,1,'68')
t('a',0,1,'ff75')
t('A',1,0,'8f45')
t('@',0,1,'e8')
t('[',1,0,'58 85c0 0f84')
t(']',0,0,'90')
t('(',0,0,'90')
t('|',1,0,'58 85c0 0f84')
t(')',0,0,'e9')
t('/',1,1,'58 c1e808 50')
t('_',1,0,'58')
t(',',0,1,'ffd6 50')
t('.',1,0,'58 ffd7')
t('^',1,0,'58 41ffd4')
t('?',1,1,'58 0fb7c0 8b0483 50')
t('!',2,0,'59 58 0fb7c0 890c83')
# Read immutable file prefix. Offset 512 maps to RVA 4096.
t('~',1,1,'58 25ff1f0000 41ffd5 3d00020000 7205 05000e0000 0fb68000004000 50')
for c,x in {'+':'01c8','-':'29c8','*':'0fafc1','&':'21c8','%':'09c8','=':'39c8 0f94c0 0fb6c0','<':'39c8 0f92c0 0fb6c0','>':'39c8 0f97c0 0fb6c0'}.items():
 t(c,2,1,'59 58 '+x+' 50')
for i in range(128):
 start=len(b)
 if chr(i) in templates:
  a,d,x=templates[chr(i)];emit(bytes([len(x),a,d]));emit(x)
  region(start+3,'Template '+chr(i))
 pad(start+32)
label('entry')
# Stage zero reads one byte of lookahead in EAX. R13 = output,
# R14D = operand depth, R15D = open function, RBP = block stack.
start=len(b)
emit('41bd05004300 4531f6 4531ff bd00004400 ffd6')
label('next')
emit('83f8ff');j('0f84','end')
emit('83f820');j('0f84','skip')
for n in [9,10,13]:
 emit('83f8'+format(n,'02x'));j('0f84','skip')
emit('4981fd006d4300');j('0f83','bad')
emit('83f83a');j('0f84','def')
emit('4585ff');j('0f84','bad')
emit('83f830');j('0f82','symbol')
emit('83f839');j('0f86','number')
emit('83f841');j('0f82','symbol')
emit('83f85a');j('0f86','upper')
emit('83f861');j('0f82','symbol')
emit('83f87a');j('0f87','symbol')
emit('83e861 41ffC6 66baFF75');j('e9','local')
label('upper');emit('83e841 4183ee01');j('0f82','bad');emit('66ba8f45')
label('local');emit('6641895500 ffc0 c1e003 f7d8 0480 41884502 4983c503');j('e9','skip')
label('number')
emit('31d2')
label('digit')
emit('81fa99999919');j('0f87','bad');j('0f85','okdigit')
emit('83f835');j('0f87','bad')
label('okdigit')
emit('6bd20a 8d5410d0 52 ffd6 5a 83f830');j('0f82','literal')
emit('83f839');j('0f86','digit')
label('literal');emit('41c6450068 41895501 4983c505 41ffc6');j('e9','next')
label('def')
emit('4585ff');j('0f85','bad')
j('e8','name');emit('833c8300');j('0f85','bad')
emit('4189c7 44892c83 b83a000000');j('e9','copy')
label('name');emit('ffd6 83f861');j('0f82','bad');emit('83f87a');j('0f87','bad');emit('c3')
label('symbol')
emit('83f87f');j('0f87','bad')
label('copy')
emit('89c2 c1e205 81c200124000 0fb60a 85c9');j('0f84','bad')
emit('440fb64201 4529c6');j('0f82','bad')
emit('440fb64202 4501c6 4883c203')
label('byte');emit('448a02 45884500 49ffc5 48ffc2 e2f1')
for c,n in zip(';@[(|])',['ret','call','if','loop','guard','close','back']):
 emit('83f8'+format(ord(c),'02x'));j('0f84',n)
label('skip');emit('ffd6');j('e9','next')
label('ret');emit('4585f6');j('0f85','bad');emit('81fd00004400');j('0f85','bad')
emit('4531ff');j('e9','skip')
label('call');j('e8','name');emit('4439f8');j('0f84','bad')
emit('8b0483 85c0');j('0f84','bad')
label('rel');emit('4983c504 4429e8 418945fc 41c6450050 49ffc5');j('e9','skip')
label('loop');emit('31d2');j('e9','open')
label('if');emit('ba01000000')
label('open');emit('81fd00004500');j('0f83','bad')
emit('895500 44897504 44896d08 4883c510 85d2');j('0f84','skip')
label('hole');emit('4983c504');j('e9','skip')
label('guard');emit('837df000');j('0f85','bad')
emit('81fd00004400');j('0f84','bad')
emit('443975f4');j('0f85','bad')
emit('c645f002 44896dfc');j('e9','hole')
label('back');emit('837df002');j('0f85','bad')
emit('8b45f8 4983c504 4429e8 418945fc 8b45fc');j('e9','patch')
label('close');emit('837df001');j('0f85','bad');emit('8b45f8')
label('patch');emit('4883ed10 44397504');j('0f85','bad')
emit('4489ea 29c2 83ea04 8910');j('e9','skip')
label('end')
emit('4585ff');j('0f85','bad')
emit('8b83b4010000 85c0');j('0f84','bad')

emit('2d05004300 894304') # temporary displacement
emit('41bd00000000')
label('prefix')
emit('4489e8 3dd0020000 720c 3df8020000 7305 2da0000000 3d00020000 7205 05000e0000 0fb68000004000 ffd7 41ffc5 4181fd00140000');j('0f82','prefix')
emit('b8e9000000 ffd7 41bd04004200')
label('disp');emit('418b4500 ffd7 49ffc5 4981fd08004200');j('0f82','disp')
emit('41bd05004300')
label('out');emit('418a4500 ffd7 49ffc5 4981fd006e4300');j('0f82','out')
emit('31c0 c3')
label('bad')
for c in b'E001 invalid seed source\n': emit('b0');emit(bytes([c]));emit('41ffd4')
emit('4883e4f0 4883ec20 b901000000')
api(3)
region(start,'Stage 0 translator')
for p,n in refs: put(p,u(labels[n]-p-4))
pad(33280)
root=Path(__file__).parent
md=Cs(CS_ARCH_X86,CS_MODE_64)
lines=[]
for a,z,title in sorted(regions):
 lines.append('\n# '+title)
 if title.startswith("Template"): z += {"0":4,"a":1,"A":1,"@":4,"[":4,"|":4,")":4}.get(title[-1],0)
 for ins in md.disasm(bytes(b[a:z]),0x400e00+a):
  i=ins.address-0x400e00
  for n,p in labels.items():
   if i==p: lines.append(n+':')
  lines.append(f'{i:04x} {ins.bytes.hex():22} {ins.mnemonic} {ins.op_str}'.rstrip())
 assert i+ins.size==z
(root/'instructions.txt').write_bytes(('\n'.join(lines)+'\n').encode())
(root/'seed.hex').write_bytes(('\n'.join(b[i:i+32].hex() for i in range(0,len(b),32))+'\n').encode())
(root/'seed.sha256').write_bytes((sha256(b).hexdigest()+'  elnovarixc.exe\n').encode())
