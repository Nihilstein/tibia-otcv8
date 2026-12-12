-- SHA-256 over the exact source bytes, using OTCv8's LuaJIT bit library.
local b=bit or bit32
if not b then return end
local xor,band,ror,shr=b.bxor,b.band,b.ror or b.rrotate,b.rshift
local K={
  0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,
  0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
  0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,
  0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
  0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,
  0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
  0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,
  0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2}
local M=4294967296
function Party.AI.sha(s)
  local h={0x6a09e667,0xbb67ae85,0x3c6ef372,0xa54ff53a,0x510e527f,0x9b05688c,0x1f83d9ab,0x5be0cd19}
  local n=#s*8
  s=s..string.char(128)..string.rep("\0",(55-#s)%64+4)..string.char(shr(n,24),band(shr(n,16),255),band(shr(n,8),255),band(n,255))
  local w={}
  for off=1,#s,64 do
    for i=1,16 do
      local j=off+4*(i-1)
      local x,y,z,v=s:byte(j,j+3)
      w[i]=((x*256+y)*256+z)*256+v
    end
    for i=17,64 do
      local x,y=w[i-15],w[i-2]
      w[i]=(w[i-16]+xor(ror(x,7),ror(x,18),shr(x,3))+w[i-7]+xor(ror(y,17),ror(y,19),shr(y,10)))%M
    end
    local a,c,d,e,f,g,j,k=h[1],h[2],h[3],h[4],h[5],h[6],h[7],h[8]
    for i=1,64 do
      local u=k+xor(ror(f,6),ror(f,11),ror(f,25))+xor(band(f,g),band(b.bnot(f),j))+K[i]+w[i]
      local v=xor(ror(a,2),ror(a,13),ror(a,22))+xor(band(a,c),band(a,d),band(c,d))
      k,j,g,f,e,d,c,a=j,g,f,(e+u)%M,d,c,a,(u+v)%M
    end
    local out={a,c,d,e,f,g,j,k}
    for i=1,8 do h[i]=(h[i]+out[i])%M end
  end
  local result=""
  for i=1,8 do result=result..string.format("%08x",h[i]) end
  return result
end
