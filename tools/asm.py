# tiny RV32I assembler for test programs (labels, the instructions our core supports)
import sys,re
R={f"x{i}":i for i in range(32)}
def reg(s): return R[s.strip()]
def enc_r(f7,rs2,rs1,f3,rd,op=0x33): return (f7<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|op
def enc_i(imm,rs1,f3,rd,op): return ((imm&0xfff)<<20)|(rs1<<15)|(f3<<12)|(rd<<7)|op
def enc_s(imm,rs2,rs1,f3): imm&=0xfff; return ((imm>>5)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|((imm&31)<<7)|0x23
def enc_b(imm,rs2,rs1,f3):
    imm&=0x1fff; return (((imm>>12)&1)<<31)|(((imm>>5)&0x3f)<<25)|(rs2<<20)|(rs1<<15)|(f3<<12)|(((imm>>1)&0xf)<<8)|(((imm>>11)&1)<<7)|0x63
def enc_j(imm,rd):
    imm&=0x1fffff; return (((imm>>20)&1)<<31)|(((imm>>1)&0x3ff)<<21)|(((imm>>11)&1)<<20)|(((imm>>12)&0xff)<<12)|(rd<<7)|0x6f
RT={'add':(0,0),'sub':(0x20,0),'sll':(0,1),'slt':(0,2),'sltu':(0,3),'xor':(0,4),'srl':(0,5),'sra':(0x20,5),'or':(0,6),'and':(0,7)}
IT={'addi':0,'slti':2,'sltiu':3,'xori':4,'ori':6,'andi':7}
BT={'beq':0,'bne':1,'blt':4,'bge':5,'bltu':6,'bgeu':7}
def assemble(src,base=0):
    lines=[]; labels={}; pc=base
    for raw in src.splitlines():
        l=raw.split('#')[0].strip()
        if not l: continue
        while ':' in l:
            lab,l=l.split(':',1); labels[lab.strip()]=pc; l=l.strip()
        if l: lines.append((pc,l,raw.strip())); pc+=4
    out=[]
    for pc,l,raw in lines:
        m=l.split(None,1); op=m[0]; a=[x.strip() for x in m[1].split(',')] if len(m)>1 else []
        def imm(s): return labels[s]-pc if s in labels else int(s,0)
        if op in RT: f7,f3=RT[op]; w=enc_r(f7,reg(a[2]),reg(a[1]),f3,reg(a[0]))
        elif op in IT: w=enc_i(int(a[2],0),reg(a[1]),IT[op],reg(a[0]),0x13)
        elif op in ('slli','srli','srai'):
            sh=int(a[2],0); f7=0x20 if op=='srai' else 0; f3=1 if op=='slli' else 5
            w=enc_i((f7<<5)|sh,reg(a[1]),f3,reg(a[0]),0x13)
        elif op in ('lw','sw','jalr'):
            mm=re.match(r'(-?\w+)\((x\d+)\)',a[1]); off=int(mm.group(1),0); base_r=reg(mm.group(2))
            if op=='lw': w=enc_i(off,base_r,2,reg(a[0]),0x03)
            elif op=='jalr': w=enc_i(off,base_r,0,reg(a[0]),0x67)
            else: w=enc_s(off,reg(a[0]),base_r,2)
        elif op in BT: w=enc_b(imm(a[2]),reg(a[1]),reg(a[0]),BT[op])
        elif op=='jal': w=enc_j(imm(a[1]),reg(a[0]))
        elif op=='ebreak': w=0x00100073
        else: raise SystemExit("unknown "+op)
        out.append((pc,w,raw))
    return out
if __name__=="__main__":
    # usage: python asm.py prog.s [base]  ->  writes prog.hex (for $readmemh) and prog.lst (listing)
    src=open(sys.argv[1]).read(); base=int(sys.argv[2],0) if len(sys.argv)>2 else 0
    words=assemble(src,base); stem=sys.argv[1].rsplit(".",1)[0]
    open(stem+".hex","w").write("".join(f"{w:08x}\n" for pc,w,raw in words))
    lst="".join(f"{pc:4d}  {w:08x}  {raw}\n" for pc,w,raw in words)
    open(stem+".lst","w").write(lst); print(lst,end="")
