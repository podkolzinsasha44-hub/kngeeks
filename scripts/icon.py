import json, math, struct, zlib
from pathlib import Path
p=Path("Assets.xcassets/AppIcon.appiconset")
p.mkdir(parents=True, exist_ok=True)
(p.parent/"Contents.json").write_text(json.dumps({"info":{"author":"xcode","version":1}}))
(p/"Contents.json").write_text(json.dumps({"images":[{"filename":"Icon.png","idiom":"universal","platform":"ios","size":"1024x1024"}],"info":{"author":"xcode","version":1}}))
n=1024
rows=[]
for y in range(n):
    row=bytearray([0])
    for x in range(n):
        X=(x-512)/512; Y=(y-512)/512
        d=math.hypot(X,Y)
        r,g,b=8,23,36
        if abs(d-.76)<.012 or abs(d-.58)<.008: r,g,b=42,174,172
        if -.68<Y<.57 and abs(X)<(Y+.68)*.48 and (Y<.22 or abs(X)>(Y-.22)*1.12): r,g,b=93,255,219
        row.extend((r,g,b))
    rows.append(row)
def chunk(t,data): return struct.pack(">I",len(data))+t+data+struct.pack(">I",zlib.crc32(t+data)&0xffffffff)
(p/"Icon.png").write_bytes(b"\x89PNG\r\n\x1a\n"+chunk(b"IHDR",struct.pack(">IIBBBBB",n,n,8,2,0,0,0))+chunk(b"IDAT",zlib.compress(b"".join(rows)))+chunk(b"IEND",b""))
