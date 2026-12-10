import struct,sys
for p in sys.argv[1:]:
    d=open(p,'rb').read(4096); o=struct.unpack_from('<I',d,0x3c)[0]
    print(hex(struct.unpack_from('<I',d,o+24+56)[0]), struct.unpack_from('<I',d,o+8)[0], p.split('CrossOver/')[-1])
