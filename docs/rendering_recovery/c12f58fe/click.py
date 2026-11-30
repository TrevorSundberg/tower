# Native pointer transport to our private Wayland output via RFB 3.8.
import os, socket, struct, time
with socket.socket(socket.AF_UNIX,socket.SOCK_STREAM) as s:
    s.settimeout(5)
    s.connect(os.path.join(os.environ['XDG_RUNTIME_DIR'],'pointer.vnc'))
    with s.makefile('rb') as r:
        assert r.read(12)==b'RFB 003.008\n'
        s.sendall(b'RFB 003.008\n')
        assert 1 in r.read(r.read(1)[0])
        s.sendall(b'\x01')
        assert r.read(4)==bytes(4)
        s.sendall(b'\x01')
        w,h=struct.unpack('!HH',r.read(4))
        assert (w,h)==(1600,1000),(w,h)
        r.read(16)
        r.read(struct.unpack('!I',r.read(4))[0])
        time.sleep(.4)
        for mask,x,y in [(0,1190,195),(1,1190,195),(0,1190,195),(0,1450,900)]:
            s.sendall(struct.pack('!BBHH',5,mask,x,y))
            time.sleep(.15)
