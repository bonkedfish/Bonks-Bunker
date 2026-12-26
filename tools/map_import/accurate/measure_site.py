"""site.py - D-196: measures every building, the trees and the ground of one site from LiDAR and writes
data/accurate/<site>.json (game map coordinates: x east, z south, metres from 810 17th Ave)."""
import json, sys, math, numpy as np, geo, raster, footprints as F, measure as M, trees as T
from scipy import ndimage as nd
from PIL import Image, ImageDraw

LM='/mnt/user-data/uploads/1Bonks_Bunker/data/map/landmarks.json'

def landmark_skips():
    d=json.load(open(LM)); ways=set(); circles=[]
    for k,v in d.items():
        for w in v.get('replaces_osm_ways',[]): ways.add(int(w))
        x,z=geo.ll_to_map(v['lat'],v['lon'])
        if 'exclusion_radius_m' in v: circles.append((float(x),float(z),float(v['exclusion_radius_m']),k))
        rot=math.radians(float(v.get('rotation_deg',0)))
        for ex in v.get('exclusions',[]):
            ex_x=x+ex[0]*math.cos(rot)+ex[1]*math.sin(rot); ex_z=z-ex[0]*math.sin(rot)+ex[1]*math.cos(rot)
            circles.append((float(ex_x),float(ex_z),float(ex[2]),k))
    return ways,circles

def to_map_utm(e,n,shift):
    lat,lon=geo.utm_to_ll(np.asarray(e)-shift[0],np.asarray(n)-shift[1]); return geo.ll_to_map(lat,lon)

def run(name, tiles, bbox, out, extra_osm=None, skip_ids=(), dorms=(), naip=None):
    lat0,lon0,lat1,lon1=bbox
    E0,N0=geo.ll_to_utm(lat0,lon0); E1,N1=geo.ll_to_utm(lat1,lon1)
    e0,n0,e1,n1=math.floor(min(E0,E1)),math.floor(min(N0,N1)),math.ceil(max(E0,E1)),math.ceil(max(N0,N1))
    P=raster.site_points(tiles,e0,n0,e1,n1,pad=0); R=raster.rasters(P,e0,n0,e1,n1)
    B=F.load(lat0,lon0,lat1,lon1)
    if extra_osm:
        B=[b for b in B if b['src']=='ms']+F.load(lat0,lon0,lat1,lon1,osm_path=extra_osm,ms_path=None) if False else B
    nds=R['dsm']-R['dtm']
    bm=nd.binary_opening((nds>2.5)&(R['multi']<0.3)&(np.abs(nd.laplace(R['dsm']))<0.6),iterations=1)
    # alignment of footprints (OSM frame) to LiDAR at 0.25 m
    img=Image.new('L',(R['W']*2,R['H']*2),0); dr=ImageDraw.Draw(img)
    for b in B:
        if b['src']!='ms': dr.polygon([((x-e0)/0.25,(n1-y)/0.25) for x,y in b['poly']],fill=1)
    fm=np.array(img).astype(bool); bm2=np.repeat(np.repeat(bm,2,0),2,1); area=nd.binary_dilation(fm,iterations=24)
    best=None
    for dy in range(-12,13):
        for dx in range(-16,17):
            s=np.roll(np.roll(fm,dy,0),dx,1); iou=(s&bm2&area).sum()/max(((s|bm2)&area).sum(),1)
            if best is None or iou>best[0]: best=(iou,dx*0.25,dy*0.25)
    shift=np.array([best[1],-best[2]])
    print(name,'alignment IoU %.3f shift E %.2f N %.2f'%(best[0],shift[0],shift[1]))
    ways,circles=landmark_skips()
    osm_polys=[b for b in B if b['src']!='ms']
    from matplotlib.path import Path
    opaths=[(Path(o['poly']),o['poly'].mean(0),o['poly'].min(0),o['poly'].max(0)) for o in osm_polys]
    def overlaps_osm(p):
        c=p.mean(0); lo=p.min(0); hi=p.max(0); pp=None
        for P,oc,olo,ohi in opaths:
            if hi[0]<olo[0] or lo[0]>ohi[0] or hi[1]<olo[1] or lo[1]>ohi[1]: continue
            if pp is None: pp=Path(p)
            if P.contains_point(c) or pp.contains_point(oc): return True
        return False
    out_b=[]; log=[]
    for b in B:
        p=b['poly']; c=p.mean(0)
        clat,clon=geo.utm_to_ll(c[0],c[1]); cx,cz=geo.ll_to_map(clat,clon)
        if b['src']!='ms' and int(b['id']) in ways: log.append(('landmark',b['tags'].get('name',b['id']))); continue
        if any(math.hypot(cx-x,cz-z)<=r for x,z,r,k in circles): log.append(('landmark area',b['tags'].get('name',b['id']))); continue
        if b['src']!='ms' and int(b['id']) in skip_ids: continue
        if b['src']=='ms' and overlaps_osm(p): continue
        r=M.measure(R,p+shift)
        if r is None: continue
        lat,lon=geo.utm_to_ll(p[:,0],p[:,1]); mx,mz=geo.ll_to_map(lat,lon)
        rec=dict(id=('osm:%d'%b['id']) if b['src']!='ms' else ('ms:%d'%b['id']), name=b['tags'].get('name',''),
                 tag=b['tags'].get('building',''), footprint=[[round(float(a),2),round(float(z),2)] for a,z in zip(mx,mz)],
                 area=round(float(r['area']),1), ground_m=round(float(r['ground']),2))
        if b['src']!='ms': rec['osm_way']=int(b['id'])
        if b['tags'].get('building:levels'): rec['osm_levels']=b['tags']['building:levels']
        if r['kind']=='missing':
            rec['kind']='not_in_lidar'; rec['present']=round(r['present'],2); out_b.append(rec); log.append(('not in 2018 lidar',rec['name'] or rec['id'])); continue
        ang=r['angle']
        if r['kind']=='pitched':
            ax=(math.cos(ang),-math.sin(ang)) if r['ridge_axis']=='u' else (-math.sin(ang),-math.cos(ang))
            rec.update(kind='pitched', roof=r['roof'], ridge_axis=[round(ax[0],4),round(ax[1],4)], eave=round(r['eave'],2), ridge=round(r['ridge'],2))
        else:
            rects=M.tier_rects(R,r,p+shift)
            tiers=[]
            for t in r['tiers']:
                rl=[]
                for q in rects.get(t['level'],[]):
                    q=np.array(q); x,z=to_map_utm(q[:,0],q[:,1],shift); rl.append([[round(float(a),2),round(float(bb),2)] for a,bb in zip(x,z)])
                if rl: tiers.append(dict(h=round(float(t['h']),2),parapet=round(float(t['parapet']),2),area=round(float(t['area']),1),rects=rl))
            tiers.sort(key=lambda t:t['h'])
            units=[]
            for u in r['units']:
                x,z=to_map_utm(u['e'],u['n'],shift)
                units.append(dict(x=round(float(x),2),z=round(float(z),2),w=round(u['w'],2),l=round(u['l'],2),yaw=round(u['yaw_map'],3),base=u['base'],h=round(min(u['h'],4.0),2)))
            rec.update(kind='flat', tiers=tiers, units=units)
        out_b.append(rec)
    trs=T.detect(R,bm)
    tree_out=[]
    for t in trs:
        x,z=to_map_utm(t['e'],t['n'],shift); tree_out.append([round(float(x),2),round(float(z),2),t['h'],t['r']])
    bb_map=[geo.ll_to_map(lat1,lon0),geo.ll_to_map(lat0,lon1)]
    data=dict(site=name, note="D-196: measured from USGS 3DEP LiDAR NE_SouthernNE_2018_D19 (QL2, flown 2018) by tools/map_import/accurate (laz14 + measure_site.py). Heights are metres above each building's measured ground; footprints are the OSM / Microsoft outlines (OSM frame); LiDAR was moved %.2f m W, %.2f m N onto them (alignment IoU %.2f)."%(shift[0],-shift[1],best[0]),
              bbox_map=[round(float(bb_map[0][0]),1),round(float(bb_map[0][1]),1),round(float(bb_map[1][0]),1),round(float(bb_map[1][1]),1)],
              lidar_shift_m=[float(shift[0]),float(shift[1])], buildings=out_b, trees=tree_out)
    json.dump(data,open(out,'w'),indent=None,separators=(',',':'))
    print(name,'buildings',len(out_b),'trees',len(tree_out)); 
    import collections; print(collections.Counter(b['kind'] for b in out_b)); 
    for l in log: print('  ',l)
    return data,R,shift
