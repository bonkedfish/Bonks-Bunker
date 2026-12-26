"""measure.py - D-196: measures one building from LiDAR rasters: ground height, flat roof tiers (as oriented
rectangles in the building's own frame), pitched roofs (gable / hip / shed with eave + ridge), parapets and rooftop
units. All heights in metres above the building's measured ground; positions in UTM (LiDAR frame)."""
import numpy as np, cv2, math
from scipy import ndimage as nd

RES = 0.5

def to_px(R, p):  # UTM -> raster (col,row) floats
    return np.c_[(p[:,0]-R['e0'])/RES, (R['n1']-p[:,1])/RES]

def to_utm(R, c, r):
    return R['e0']+(np.asarray(c)+0.5)*RES, R['n1']-(np.asarray(r)+0.5)*RES

def dominant_angle(poly):
    """Edge-length weighted dominant direction (radians, mod 90 deg) of a polygon in UTM."""
    d=np.roll(poly,-1,0)-poly; L=np.hypot(d[:,0],d[:,1]); a=np.arctan2(d[:,1],d[:,0])%(math.pi/2)
    best=None
    for t in np.linspace(0,math.pi/2,181)[:-1]:
        dd=np.abs(((a-t+math.pi/4)%(math.pi/2))-math.pi/4)
        s=(L*np.cos(dd*4)**2*(dd<math.pi/16)).sum()
        if best is None or s>best[0]: best=(s,t)
    return best[1]

def rects_from_mask(mask):
    """Greedy rectangle cover of a boolean mask (rows x cols): returns list of (r0,c0,r1,c1) inclusive-exclusive."""
    m=mask.copy(); out=[]
    H,W=m.shape
    runs={}
    for r in range(H):
        row=m[r]; c=0
        while c<W:
            if row[c]:
                c0=c
                while c<W and row[c]: c+=1
                runs.setdefault((c0,c),[]).append(r)
            else: c+=1
    # merge vertically contiguous identical runs
    for (c0,c1),rows in runs.items():
        rows.sort(); s=rows[0]; p=rows[0]
        for r in rows[1:]+[None]:
            if r is not None and r==p+1: p=r; continue
            out.append((s,c0,p+1,c1))
            if r is not None: s=p=r
    return out

def _measure_full(R, poly, tags=None):
    H,W=R['H'],R['W']
    px=to_px(R,poly)
    m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.round(px*4).astype(np.int32)],1,shift=2); m=m.astype(bool)
    area=m.sum()*RES*RES
    if m.sum()<12: return None
    core=nd.binary_erosion(m,iterations=1)
    if core.sum()<6: core=m
    ring=nd.binary_dilation(m,iterations=8)&~nd.binary_dilation(m,iterations=2)
    gh=ring&(R['ground_hits']>0)
    g=float(np.median(R['dtm'][gh])) if gh.sum()>=10 else float(np.median(R['dtm'][m]))
    h=R['dsm']-g
    hv=h[core]
    res=dict(ground=g, area=area, present=float((hv>2.0).mean()))
    if res['present']<0.35:
        res['kind']='missing'; return res
    ang=dominant_angle(poly); res['angle']=ang
    gy,gx=np.gradient(R['dsm'],RES)
    slope=np.hypot(gx,gy); aspect=np.arctan2(-gy,gx)  # radians, 0 = east, ccw, in map-north-up
    sl=nd.median_filter(slope,3)
    roof=core&(h>1.5)
    pitched=roof&(sl>0.25)&(sl<2.0)
    flat=roof&(sl<=0.15)
    pf=pitched.sum()/max(roof.sum(),1)
    res['pitched_frac']=float(pf)
    if pf>0.55:
        # pitched building: ridge direction from aspect bins relative to the dominant axis
        rel=(aspect[pitched]-ang)%(2*math.pi)
        bins=np.round(rel/(math.pi/2)).astype(int)%4   # 0:+u 1:+v 2:-u 3:-v facing
        cnt=np.bincount(bins,minlength=4)/max(len(bins),1)
        a_u=cnt[0]+cnt[2]; a_v=cnt[1]+cnt[3]
        hp=h[pitched&core]
        eave=float(np.percentile(hp,8)); ridge=float(np.percentile(hp,99))
        if min(a_u,a_v)>0.28: kind='hip'
        elif min(cnt[0],cnt[2])<0.08 and min(cnt[1],cnt[3])<0.08: kind='shed'
        else: kind='gable'
        ridge_axis = 'u' if a_v>=a_u else 'v'   # faces point along v -> ridge runs along u
        res.update(kind='pitched', roof=kind, ridge_axis=ridge_axis, eave=eave, ridge=ridge, faces=[float(x) for x in cnt])
        return res
    # flat / stepped: height tiers by 1-D clustering of flat-pixel heights
    fv=h[flat] if flat.sum()>20 else hv
    lo,hi=np.percentile(fv,1),np.percentile(fv,99.5)
    bins=np.arange(lo-0.5,hi+0.6,0.1)
    hist,_=np.histogram(fv,bins); k=np.exp(-0.5*(np.arange(-6,7)/2.5)**2); dens=np.convolve(hist,k/k.sum(),'same')
    peaks=[i for i in range(1,len(dens)-1) if dens[i]>=dens[i-1] and dens[i]>dens[i+1] and dens[i]*0.1*len(fv)>0]
    cent=(bins[:-1]+0.05)
    mass=[hist[max(0,i-5):i+6].sum()*RES*RES for i in peaks]
    keep=[(cent[i],ms) for i,ms in zip(peaks,mass) if ms>=max(12.0,0.03*area)]
    if not keep: keep=[(float(np.median(fv)),area)]
    levels=sorted(set(round(float(c),2) for c,_ in keep))
    # merge levels closer than 0.6 m
    merged=[]
    for L in levels:
        if merged and L-merged[-1]<0.6: merged[-1]=(merged[-1]+L)/2
        else: merged.append(L)
    levels=np.array(merged)
    lab=np.full((H,W),-1,int)
    roofpx=core&(h>1.0)
    d=np.abs(h[roofpx][:,None]-levels[None,:]); lab[roofpx]=np.argmin(d,1)
    # smooth labels, spread them over the whole footprint (+2 px) so the outline is fully covered
    for _ in range(2):
        lab2=lab.copy()
        for i in range(len(levels)):
            frac=nd.uniform_filter((lab==i).astype(float),5)
            lab2[(frac>0.6)&roofpx]=i
        lab=lab2
    known=lab>=0
    grow=nd.binary_dilation(m,iterations=2)
    if known.any():
        idx=nd.distance_transform_edt(~known,return_distances=False,return_indices=True)
        lab=np.where(grow,lab[tuple(idx)],-1)
    # tier heights + parapets
    tiers=[]
    edge=m&~nd.binary_erosion(m,iterations=2)
    for i,L in enumerate(levels):
        t=(lab==i)&m
        a=t.sum()*RES*RES
        if a<4: continue
        tf=t&flat; hh=float(np.median(h[tf])) if tf.sum()>5 else float(L)
        e=t&edge
        e=e&(R['multi']<0.15)
        par=float(np.clip(np.percentile(h[e],75)-hh,0,1.5)) if e.sum()>8 else 0.0
        par=par if par>=0.25 else 0.0
        tiers.append(dict(level=i,h=round(hh,2),parapet=round(par,2),area=round(a,1)))
    res.update(kind='flat', tiers=tiers, labels=lab, levels=levels.tolist())
    # rooftop units: compact blobs >= 0.8 m above the tier they sit on
    units=[]
    tierh=np.full((H,W),np.nan)
    for tdict in tiers: tierh[(lab==tdict['level'])]=tdict['h']
    up=core&(h-tierh>0.8)&(h-tierh<6)
    cc,n=nd.label(up)
    for j in range(1,n+1):
        b=cc==j; a=b.sum()*RES*RES
        if a<1.5 or a>60: continue
        rr,cc_=np.nonzero(b); pts=np.c_[cc_+0.5,rr+0.5].astype(np.float32)
        (cx,cy),(w_,l_),an=cv2.minAreaRect(pts) if len(pts)>=3 else ((cc_.mean(),rr.mean()),(1,1),0)
        ex,ny=to_utm(R,cx-0.5,cy-0.5)
        units.append(dict(e=float(ex),n=float(ny),w=float(max(w_,1)*RES),l=float(max(l_,1)*RES),yaw_map=float(math.radians(an)),
                          h=round(float(np.percentile(h[b],90)-np.nanmedian(tierh[b])),2),base=round(float(np.nanmedian(tierh[b])),2)))
    res['units']=units
    return res

def tier_rects(R, res, poly, cell=0.5):
    R=res.get('_crop',R)
    """Oriented rectangles (UTM corner lists) per tier: the tier label map resampled into the building frame."""
    ang=res['angle']; ca,sa=math.cos(ang),math.sin(ang)
    c0=poly.mean(0)
    uv=np.c_[(poly[:,0]-c0[0])*ca+(poly[:,1]-c0[1])*sa, -(poly[:,0]-c0[0])*sa+(poly[:,1]-c0[1])*ca]
    u0,v0=uv.min(0)-1.0; u1,v1=uv.max(0)+1.0
    nu=int(math.ceil((u1-u0)/cell)); nv=int(math.ceil((v1-v0)/cell))
    uu=u0+(np.arange(nu)+0.5)*cell; vv=v0+(np.arange(nv)+0.5)*cell
    U,V=np.meshgrid(uu,vv)
    E=c0[0]+U*ca-V*sa; N=c0[1]+U*sa+V*ca
    col=np.clip(((E-R['e0'])/RES).astype(int),0,R['W']-1); row=np.clip(((R['n1']-N)/RES).astype(int),0,R['H']-1)
    lab=res['labels'][row,col]
    out={}
    for t in res['tiers']:
        rs=rects_from_mask(lab==t['level'])
        L=[]
        for (r0,cc0,r1,cc1) in rs:
            if (r1-r0)*(cc1-cc0)*cell*cell<0.5: continue
            ua,ub=u0+cc0*cell,u0+cc1*cell; va,vb=v0+r0*cell,v0+r1*cell
            L.append([[c0[0]+u*ca-v*sa, c0[1]+u*sa+v*ca] for u,v in ((ua,va),(ub,va),(ub,vb),(ua,vb))])
        out[t['level']]=L
    return out


def crop(R, poly, pad=14):
    px=to_px(R,poly); c0=max(int(px[:,0].min())-pad,0); r0=max(int(px[:,1].min())-pad,0)
    c1=min(int(px[:,0].max())+pad+1,R['W']); r1=min(int(px[:,1].max())+pad+1,R['H'])
    C={k:(v[r0:r1,c0:c1] if isinstance(v,np.ndarray) else v) for k,v in R.items()}
    C['W']=c1-c0; C['H']=r1-r0; C['e0']=R['e0']+c0*RES; C['n1']=R['n1']-r0*RES
    return C

def measure(R, poly, tags=None):
    C=crop(R,poly)
    r=_measure_full(C,poly,tags)
    if r is not None: r['_crop']=C
    return r
