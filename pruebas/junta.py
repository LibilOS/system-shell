# Une PNG RGB/RGBA de 8 bits en una fila, sin bibliotecas.
import zlib,struct,sys
def lee(f):
    d=open(f,'rb').read(); p=8; z=b''
    while p<len(d):
        n,=struct.unpack('>I',d[p:p+4]); k=d[p+4:p+8]; c=d[p+8:p+8+n]; p+=12+n
        if k==b'IHDR': w,h,b,t=struct.unpack('>IIBB',c[:10])
        if k==b'IDAT': z+=c
    q={2:3,6:4}[t]; r=zlib.decompress(z); s=w*q; ant=bytearray(s); o=[]
    for y in range(h):
        i=y*(s+1); ft=r[i]; l=bytearray(r[i+1:i+1+s])
        for x in range(s):
            a=l[x-q] if x>=q else 0; u=ant[x]; e=ant[x-q] if x>=q else 0
            if ft==1: v=a
            elif ft==2: v=u
            elif ft==3: v=(a+u)//2
            elif ft==4:
                g=a+u-e; pa,pb,pc=abs(g-a),abs(g-u),abs(g-e); v=a if pa<=pb and pa<=pc else u if pb<=pc else e
            else: v=0
            l[x]=(l[x]+v)&255
        ant=l; o.append(bytes(l) if q==3 else b''.join(bytes(l[j:j+3]) for j in range(0,s,4)))
    return w,h,o
im=[lee(f) for f in sys.argv[2:]]; H=max(i[1] for i in im); g=b'\x80\x80\x80'*8
fl=b''.join(b'\0'+g.join(i[2][y] if y<i[1] else b'\0\0\0'*i[0] for i in im) for y in range(H)); W=sum(i[0] for i in im)+8*(len(im)-1)
c=lambda k,d: struct.pack('>I',len(d))+k+d+struct.pack('>I',zlib.crc32(k+d))
open(sys.argv[1],'wb').write(b'\x89PNG\r\n\x1a\n'+c(b'IHDR',struct.pack('>IIBBBBB',W,H,8,2,0,0,0))+c(b'IDAT',zlib.compress(fl))+c(b'IEND',b''))
