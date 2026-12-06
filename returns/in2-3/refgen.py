# Independent double-precision reference for in2-3 test vectors.
# Implements ST 2084 PQ, BT.2100 HLG, BT.2020/BT.709<->XYZ, CIELAB (D65),
# ICtCp + delta E ITP (BT.2124). Used ONLY to generate reference literals
# for the Swift tests; the Swift code is a separate implementation.
import math

# --- PQ (ST 2084), Y normalized: 1.0 = 10000 nits
M1 = 2610.0/16384.0; M2 = 2523.0/4096.0*128.0
C1 = 3424.0/4096.0; C2 = 2413.0/4096.0*32.0; C3 = 2392.0/4096.0*32.0
def pq_encode_nits(nits):
    y = nits/10000.0
    ym = y**M1
    return ((C1 + C2*ym)/(1.0 + C3*ym))**M2
def pq_decode_nits(v):
    vm = v**(1.0/M2)
    num = max(vm - C1, 0.0); den = C2 - C3*vm
    return 10000.0 * (num/den)**(1.0/M1)

# --- HLG (BT.2100), scene linear E in [0,1]
A_HLG = 0.17883277; B_HLG = 1.0 - 4.0*A_HLG; C_HLG = 0.5 - A_HLG*math.log(4.0*A_HLG)
def hlg_oetf(e):
    if e <= 0.0: return 0.0
    if e <= 1.0/12.0: return math.sqrt(3.0*e)
    return A_HLG*math.log(12.0*e - B_HLG) + C_HLG
def hlg_oetf_inv(ep):
    if ep <= 0.0: return 0.0
    if ep <= 0.5: return ep*ep/3.0
    return (math.exp((ep - C_HLG)/A_HLG) + B_HLG)/12.0

# --- RGB<->XYZ matrices from primaries (xy), white D65
def matrix_from_primaries(prim, white=(0.3127,0.3290)):
    (xr,yr),(xg,yg),(xb,yb) = prim
    Xw = white[0]/white[1]; Yw = 1.0; Zw = (1-white[0]-white[1])/white[1]
    def cols(x,y): return (x/y, 1.0, (1-x-y)/y)
    Xr,Yr,Zr = cols(xr,yr); Xg,Yg,Zg = cols(xg,yg); Xb,Yb,Zb = cols(xb,yb)
    M = [[Xr,Xg,Xb],[Yr,Yg,Yb],[Zr,Zg,Zb]]
    # solve M * (Sr,Sg,Sb) = white
    import itertools
    def solve3(A,b):
        # gaussian elimination
        M=[row[:]+[bb] for row,bb in zip(A,b)]
        for i in range(3):
            p=max(range(i,3),key=lambda r:abs(M[r][i])); M[i],M[p]=M[p],M[i]
            for r in range(i+1,3):
                f=M[r][i]/M[i][i]
                for c in range(i,4): M[r][c]-=f*M[i][c]
        x=[0]*3
        for i in (2,1,0):
            x[i]=(M[i][3]-sum(M[i][c]*x[c] for c in range(i+1,3)))/M[i][i]
        return x
    S = solve3([r[:] for r in M],[Xw,Yw,Zw])
    for c in range(3):
        for r in range(3): M[r][c]*=S[c]
    return M
def inv3(M):
    a,b,c=M[0]; d,e,f=M[1]; g,h,i=M[2]
    A=e*i-f*h; B=-(d*i-f*g); C=d*h-e*g
    det=a*A+b*B+c*C
    return [[A/det,-(b*i-c*h)/det,(b*f-c*e)/det],
            [B/det,(a*i-c*g)/det,-(a*f-c*d)/det],
            [C/det,-(a*h-b*g)/det,(a*e-b*d)/det]]
P2020 = ((0.708,0.292),(0.170,0.797),(0.131,0.046))
P709  = ((0.64,0.33),(0.30,0.60),(0.15,0.06))
M2020 = matrix_from_primaries(P2020); M2020inv = inv3(M2020)
M709  = matrix_from_primaries(P709);  M709inv  = inv3(M709)
def mv(M,v): return [sum(M[r][c]*v[c] for c in range(3)) for r in range(3)]
def rgb2020_to_xyz(rgb): return mv(M2020,rgb)
def xyz_to_rgb709(xyz): return mv(M709inv,xyz)

# --- CIELAB D65
def f_lab(t): return t**(1/3) if t > (6/29)**3 else t/(3*(6/29)**2) + 4/29
XN,YN,ZN = 0.95047, 1.0, 1.08883
def xyz_to_lab(xyz):
    fx,fy,fz = f_lab(xyz[0]/XN), f_lab(xyz[1]/YN), f_lab(xyz[2]/ZN)
    return [116*fy-16, 500*(fx-fy), 200*(fy-fz)]
def f_lab_inv(ft): return ft**3 if ft > 6/29 else 3*(6/29)**2*(ft-4/29)
def lab_to_xyz(lab):
    fy=(lab[0]+16)/116; fx=fy+lab[1]/500; fz=fy-lab[2]/200
    return [XN*f_lab_inv(fx), YN*f_lab_inv(fy), ZN*f_lab_inv(fz)]

# --- perceptual gamut map: constant L*,h; binary-search chroma into 709 gamut
def gamut_map_2020_to_709(rgb, iters=60):
    xyz = rgb2020_to_xyz(rgb)
    def in_gamut(x):
        r = xyz_to_rgb709(x)
        return all(-1e-6 <= c <= 1.0+1e-6 for c in r)
    if in_gamut(xyz):
        r = xyz_to_rgb709(xyz)
        return [min(max(c,0.0),1.0) for c in r]
    lab = xyz_to_lab(xyz); L,a,b = lab
    C = math.hypot(a,b)
    lo, hi = 0.0, C
    h = math.atan2(b,a)
    for _ in range(iters):
        mid = 0.5*(lo+hi)
        cand = lab_to_xyz([L, mid*math.cos(h), mid*math.sin(h)])
        if in_gamut(cand): lo = mid
        else: hi = mid
    r = xyz_to_rgb709(lab_to_xyz([L, lo*math.cos(h), lo*math.sin(h)]))
    return [min(max(c,0.0),1.0) for c in r]

# --- ICtCp (BT.2100-2) and delta E ITP (BT.2124)
MXT = [[1688.0/4096.0, 2146.0/4096.0, 262.0/4096.0],
       [ 683.0/4096.0, 2951.0/4096.0, 462.0/4096.0],
       [  99.0/4096.0,  309.0/4096.0, 3688.0/4096.0]]
def rgb2020_lin_to_ictcp(rgb):
    lms = mv(MXT, rgb)
    lpmp = [pq_encode_nits(max(c,0.0)*10000.0) for c in lms]
    I  = 0.5*lpmp[0] + 0.5*lpmp[1]
    Ct = (6610*lpmp[0] - 13613*lpmp[1] + 7003*lpmp[2])/4096.0
    Cp = (17933*lpmp[0] - 17390*lpmp[1] - 543*lpmp[2])/4096.0
    return [I,Ct,Cp]
def delta_e_itp(a,b):
    return 720.0*math.sqrt((a[0]-b[0])**2 + 0.25*(a[1]-b[1])**2 + 0.25*(a[2]-b[2])**2)

f = lambda x: f"{x:.9g}"
print("// --- PQ known code values (nits -> code, code -> nits)")
for n in (0.005, 1.0, 100.0, 1000.0, 4000.0, 10000.0):
    v = pq_encode_nits(n); back = pq_decode_nits(v)
    print(f"//  pq_encode({f(n)}) = {f(v)} ; pq_decode({f(v)}) = {f(back)}")
print("// --- HLG known pairs (scene linear -> code)")
for e in (0.0, 1/48, 1/12, 0.25, 0.5, 1.0):
    v = hlg_oetf(e); back = hlg_oetf_inv(v)
    print(f"//  hlg_oetf({f(e)}) = {f(v)} ; hlg_oetf_inv({f(v)}) = {f(back)}")
print("// --- BT.2020 RGB->XYZ matrix rows (computed from primaries)")
for r in M2020: print("//  [" + ", ".join(f(x) for x in r) + "]")
print("// --- BT.709 XYZ->RGB matrix rows (inverse, computed from primaries)")
for r in M709inv: print("//  [" + ", ".join(f(x) for x in r) + "]")
print("// --- XYZ of BT.2020 primaries + white")
for name,rgb in (("R2020",(1,0,0)),("G2020",(0,1,0)),("B2020",(0,0,1)),("W2020",(1,1,1))):
    print(f"//  {name} xyz = [{', '.join(f(x) for x in rgb2020_to_xyz(list(rgb)))}]")
print("// --- CIELAB of BT.2020 primaries (D65)")
for name,rgb in (("R2020",(1,0,0)),("G2020",(0,1,0)),("B2020",(0,0,1))):
    print(f"//  {name} lab = [{', '.join(f(x) for x in xyz_to_lab(rgb2020_to_xyz(list(rgb))))}]")
print("// --- perceptual gamut map 2020->709 of 2020 primaries + in-gamut neutral")
for name,rgb in (("R2020",(1,0,0)),("G2020",(0,1,0)),("B2020",(0,0,1)),
                 ("NEUTRAL50",(0.5,0.5,0.5)),("INGAMUT",(0.5,0.2,0.3))):
    print(f"//  gamutmap({name}) = [{', '.join(f(x) for x in gamut_map_2020_to_709(list(rgb)))}]")
print("// --- ICtCp of known linear 2020 RGB")
pairs = [((1,1,1),(0.5,0.5,0.5)),((1,0,0),(0,0,1)),((0.18,0.18,0.18),(0.2,0.2,0.2)),
         ((0.5,0.5,0.5),(0.5,0.5,0.55))]
for i,(a,b) in enumerate(pairs):
    ia, ib = rgb2020_lin_to_ictcp(list(a)), rgb2020_lin_to_ictcp(list(b))
    print(f"//  pair{i}: ictcp({a}) = [{', '.join(f(x) for x in ia)}]")
    print(f"//  pair{i}: ictcp({b}) = [{', '.join(f(x) for x in ib)}]")
    print(f"//  pair{i}: dE_ITP = {f(delta_e_itp(ia,ib))}")

# --- mobius / bt1886 (as carried in LabColorCurves.swift), double precision
def mobius(x, peak, j):
    if x <= j: return x
    a = -j*j*(peak-1)/(j*j-2*j+peak)
    b = (j*j-2*j*peak+peak)/(peak-1)
    scale = (b*b+2*b*j+j*j)/(b-a)
    return scale*(x+a)/(x+b)
def bt1886_coef(lw, lb):
    vw = lw**(1/2.4); vb = lb**(1/2.4)
    return ((vw-vb)**2.4, vb/(vw-vb))
def bt1886_enc(nits, a, b): return min(max((max(nits,0)/a)**(1/2.4)-b, 0), 1)
def bt1886_dec(v, a, b):
    x = v+b; return a*x*x**1.4
print("// --- mobius known values (peak=4.0, knee=0.5)")
for x in (0.0, 0.25, 0.5, 1.0, 2.0, 4.0):
    print(f"//  mobius({f(x)}, 4.0, 0.5) = {f(mobius(x,4.0,0.5))}")
print("// --- bt1886 known values (white=100, black=0.1)")
a,b = bt1886_coef(100.0, 0.1)
print(f"//  coef: a={f(a)} b={f(b)}")
for n in (0.0, 0.1, 10.0, 50.0, 100.0):
    v = bt1886_enc(n,a,b)
    print(f"//  enc({f(n)}) = {f(v)} ; dec({f(v)}) = {f(bt1886_dec(v,a,b))}")
print("// --- gamut map: more in-gamut colors (must be unchanged)")
for name,rgb in (("DULLA",(0.3,0.28,0.29)),("DULLB",(0.2,0.15,0.1)),("W80",(0.8,0.8,0.8))):
    m = gamut_map_2020_to_709(list(rgb))
    print(f"//  gamutmap({name}{rgb}) = [{', '.join(f(x) for x in m)}]")
