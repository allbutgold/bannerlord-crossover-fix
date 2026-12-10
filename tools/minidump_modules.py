import struct,sys
d=open(sys.argv[1],'rb').read()
sig,ver,n,rva=struct.unpack_from('<4sIII',d,0)
streams={}
for i in range(n):
    t,sz,r=struct.unpack_from('<III',d,rva+12*i); streams[t]=(sz,r)
def s16(r):
    l=struct.unpack_from('<I',d,r)[0]; return d[r+4:r+4+l].decode('utf-16le')
mods=[]
sz,r=streams[4]; cnt=struct.unpack_from('<I',d,r)[0]
for i in range(cnt):
    o=r+4+108*i; base,size=struct.unpack_from('<QI',d,o); nrva=struct.unpack_from('<I',d,o+20)[0]
    mods.append((base,size,s16(nrva)))
addr=int(sys.argv[2],16)
for b,s,nm in sorted(mods):
    if b<=addr<b+s: print('HIT',hex(b),hex(addr-b),nm)
# exception stream
if 6 in streams:
    sz,r=streams[6]; tid=struct.unpack_from('<I',d,r)[0]; code,flags,rec,eaddr=struct.unpack_from('<IIQQ',d,r+8)
    print('exc tid',tid,hex(code),hex(eaddr))
    np_=struct.unpack_from('<I',d,r+32)[0]; print('params',[hex(x) for x in struct.unpack_from('<%dQ'%np_,d,r+40)])
print(len(mods),'modules'); 
for b,s,nm in sorted(mods):
    if 'wine' in nm.lower() or 'd3d' in nm.lower() or 'dxgi' in nm.lower() or b>0x6f0000000000: print(hex(b),hex(s),nm)
