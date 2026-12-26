"""raster.py - D-196: LiDAR points -> 0.5 m rasters (UTM 14N) for one site: DSM (highest return), DTM (ground,
gaps filled), nDSM, return-count share (vegetation hint)."""
import numpy as np, geo, glob
from scipy import ndimage as nd

RES = 0.5

def site_points(tiles, e0, n0, e1, n1, pad=10.0):
    xs=[];ys=[];zs=[];cs=[];rs=[];ns=[]
    for t in tiles:
        x,y,z,c,r,n = geo.read_pts(t)
        k=(x>=e0-pad)&(x<=e1+pad)&(y>=n0-pad)&(y<=n1+pad)&(c!=7)&(c!=18)
        xs.append(x[k]);ys.append(y[k]);zs.append(z[k]);cs.append(c[k]);rs.append(r[k]);ns.append(n[k])
    return [np.concatenate(a) for a in (xs,ys,zs,cs,rs,ns)]

def rasters(P, e0, n0, e1, n1):
    x,y,z,c,r,n = P
    W=int(np.ceil((e1-e0)/RES)); H=int(np.ceil((n1-n0)/RES))
    ix=np.clip(((x-e0)/RES).astype(int),0,W-1); iy=np.clip(((n1-y)/RES).astype(int),0,H-1)
    dsm=np.full((H,W),-1e9); np.maximum.at(dsm,(iy,ix),z)
    g=c==2
    gs=np.zeros((H,W)); gc=np.zeros((H,W)); np.add.at(gs,(iy[g],ix[g]),z[g]); np.add.at(gc,(iy[g],ix[g]),1)
    dtm=np.where(gc>0,gs/np.maximum(gc,1),np.nan)
    multi=np.zeros((H,W)); tot=np.zeros((H,W)); np.add.at(multi,(iy,ix),(n>1).astype(float)); np.add.at(tot,(iy,ix),1)
    miss=dsm<-1e8
    if miss.any():
        idx=nd.distance_transform_edt(miss,return_distances=False,return_indices=True); dsm=dsm[tuple(idx)]
    # DTM: ground mean per pixel; gaps (under buildings, trees) filled by normalized convolution at growing scales
    known=~np.isnan(dtm); filled=dtm.copy(); d=np.where(known,dtm,0.0); w=known.astype(float)
    for s in (2,5,12,30,80):
        num=nd.uniform_filter(d*w,s*2+1); den=nd.uniform_filter(w,s*2+1)
        est=np.where(den>1e-4,num/np.maximum(den,1e-9),np.nan)
        hole=np.isnan(filled); filled[hole]=est[hole]
    if np.isnan(filled).any():
        idx=nd.distance_transform_edt(np.isnan(filled),return_distances=False,return_indices=True); filled=filled[tuple(idx)]
    return dict(dsm=dsm,dtm=filled,ground_hits=gc,multi=multi/np.maximum(tot,1),hits=tot,e0=e0,n0=n0,e1=e1,n1=n1,W=W,H=H)
