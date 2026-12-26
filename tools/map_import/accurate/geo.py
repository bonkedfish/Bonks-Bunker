"""geo.py - D-196 helpers: UTM (GRS80/NAD83) <-> lat/lon, the game's MapProjection, PTS1 reader."""
import numpy as np, struct, math

A = 6378137.0; F = 1/298.257222101; K0 = 0.9996
E2 = F*(2-F); EP2 = E2/(1-E2)

def utm_to_ll(E, N, zone=14):
    E = np.asarray(E, float) - 500000.0; N = np.asarray(N, float)
    lon0 = math.radians(-183 + 6*zone)
    M = N / K0
    mu = M / (A*(1 - E2/4 - 3*E2**2/64 - 5*E2**3/256))
    e1 = (1 - math.sqrt(1-E2)) / (1 + math.sqrt(1-E2))
    phi1 = mu + (3*e1/2 - 27*e1**3/32)*np.sin(2*mu) + (21*e1**2/16 - 55*e1**4/32)*np.sin(4*mu) \
        + (151*e1**3/96)*np.sin(6*mu) + (1097*e1**4/512)*np.sin(8*mu)
    s, c, t = np.sin(phi1), np.cos(phi1), np.tan(phi1)
    N1 = A/np.sqrt(1-E2*s*s); T1 = t*t; C1 = EP2*c*c; R1 = A*(1-E2)/(1-E2*s*s)**1.5
    D = E/(N1*K0)
    lat = phi1 - (N1*t/R1)*(D*D/2 - (5+3*T1+10*C1-4*C1*C1-9*EP2)*D**4/24 + (61+90*T1+298*C1+45*T1*T1-252*EP2-3*C1*C1)*D**6/720)
    lon = lon0 + (D - (1+2*T1+C1)*D**3/6 + (5-2*C1+28*T1-3*C1*C1+8*EP2+24*T1*T1)*D**5/120)/c
    return np.degrees(lat), np.degrees(lon)

def ll_to_utm(lat, lon, zone=14):
    lat = np.radians(np.asarray(lat, float)); lon = np.radians(np.asarray(lon, float))
    lon0 = math.radians(-183 + 6*zone)
    s, c, t = np.sin(lat), np.cos(lat), np.tan(lat)
    Nn = A/np.sqrt(1-E2*s*s); T = t*t; C = EP2*c*c; Aa = c*(lon-lon0)
    M = A*((1-E2/4-3*E2**2/64-5*E2**3/256)*lat - (3*E2/8+3*E2**2/32+45*E2**3/1024)*np.sin(2*lat)
           + (15*E2**2/256+45*E2**3/1024)*np.sin(4*lat) - (35*E2**3/3072)*np.sin(6*lat))
    E = K0*Nn*(Aa+(1-T+C)*Aa**3/6+(5-18*T+T*T+72*C-58*EP2)*Aa**5/120) + 500000.0
    N = K0*(M+Nn*t*(Aa*Aa/2+(5-T+9*C+4*C*C)*Aa**4/24+(61-58*T+T*T+600*C-330*EP2)*Aa**6/720))
    return E, N

# The game's MapProjection (scripts/world/map_projection.gd), centre = 810 17th Ave.
CLAT, CLON = 40.6825183, -99.1036165
MLAT = 110540.0
MLON = 111320.0*math.cos(math.radians(CLAT))
def ll_to_map(lat, lon):
    return (np.asarray(lon)-CLON)*MLON, -(np.asarray(lat)-CLAT)*MLAT
def map_to_ll(x, z):
    return CLAT - np.asarray(z)/MLAT, CLON + np.asarray(x)/MLON

def read_pts(path):
    with open(path, 'rb') as f:
        assert f.read(4) == b'PTS1'
        n = struct.unpack('<Q', f.read(8))[0]
        sc = struct.unpack('<3d', f.read(24)); of = struct.unpack('<3d', f.read(24))
        rec = np.frombuffer(f.read(n*16), dtype=np.dtype([('x','<i4'),('y','<i4'),('z','<i4'),('c','u1'),('r','u1'),('n','u1'),('p','u1')]))
    x = rec['x']*sc[0]+of[0]; y = rec['y']*sc[1]+of[1]; z = rec['z']*sc[2]+of[2]
    return x, y, z, rec['c'], rec['r'], rec['n']
