"""trees.py - D-196: individual trees from LiDAR: canopy height model (non-building, multi-return-rich) -> local
maxima -> tree top, height and crown radius (watershed-free: radius from the area of the crown blob each top owns)."""
import numpy as np
from scipy import ndimage as nd
RES=0.5

def detect(R, building_mask, min_h=3.0):
    chm=R['dsm']-R['dtm']
    veg=(chm>min_h)&(~nd.binary_dilation(building_mask,iterations=2))&((R['multi']>0.12)|(np.abs(nd.laplace(R['dsm']))>0.8))
    veg=nd.binary_opening(veg,iterations=1)
    c=np.where(veg,nd.gaussian_filter(chm,1.0),0)
    # window grows with height: ~ crown radius rule of thumb
    # window grows with tree height (crown width ~ 0.6 x height for Plains street trees)
    m7=nd.maximum_filter(c,size=9); m11=nd.maximum_filter(c,size=13); m15=nd.maximum_filter(c,size=17)
    mx=np.where(c<8,m7,np.where(c<14,m11,m15))
    tops=(c>=mx-1e-6)&veg&(c>min_h)
    lab,n=nd.label(tops)
    pts=nd.center_of_mass(tops,lab,range(1,n+1))
    out=[]
    # crown ownership: nearest top within the vegetation mask
    if n==0: return out
    marker=np.zeros(c.shape,int)
    for i,(r,cc) in enumerate(pts): marker[int(r),int(cc)]=i+1
    dist,idx=nd.distance_transform_edt(marker==0,return_indices=True)
    own=marker[idx[0],idx[1]]*veg*(dist<16)
    areas=np.bincount(own.ravel(),minlength=n+1)
    for i,(r,cc) in enumerate(pts):
        h=float(chm[int(r),int(cc)]); a=areas[i+1]*RES*RES
        if a<3: continue
        e=R['e0']+(cc+0.5)*RES; nn=R['n1']-(r+0.5)*RES
        out.append(dict(e=float(e),n=float(nn),h=round(h,1),r=round(float(np.sqrt(a/np.pi)),1)))
    return out
