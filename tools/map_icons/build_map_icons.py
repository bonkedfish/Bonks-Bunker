# Bonk's Bunker D-211: writes one white-on-dark-outline SVG per map place (64 x 64). Each icon = white filled shapes (F),
# white lines (L: path, width), dark detail lines (D: path, width) and dark filled details (K).
# Usage: python3 build_map_icons.py <out folder>
import sys, os, math
I = {}
def icon(id, F="", L=(), D=(), K=""): I[id] = (F, L, D, K)
def P(d): return f'<path d="{d}"/>'
def C(x, y, r): return f'<circle cx="{x}" cy="{y}" r="{r}"/>'
def R(x, y, w, h, r=0): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}"/>'
def E(x, y, a, b): return f'<ellipse cx="{x}" cy="{y}" rx="{a}" ry="{b}"/>'
def star(cx, cy, r, r2, n=5, rot=-90):
    return "M" + "L".join(f"{cx+(r if i%2==0 else r2)*math.cos(math.radians(rot+i*180/n)):.1f} {cy+(r if i%2==0 else r2)*math.sin(math.radians(rot+i*180/n)):.1f}" for i in range(2*n)) + "Z"

icon("bonk_house", P("M32 7L58 31H50V56H14V31H6Z"), K=P("M32 48C24 42 22 38 22 34.500C22 29 29 28 32 33C35 28 42 29 42 34.500C42 38 40 42 32 48Z"))
icon("yanney_heritage_park", C(32,20,14)+C(21,30,12)+C(43,30,12)+R(28,34,8,24))
icon("yanney_gardens", "".join(C(32+13*math.cos(math.radians(a)), 23+13*math.sin(math.radians(a)), 7.5) for a in range(-90,270,60))+P("M32 50C24 40 14 43 12 45C16 53 26 55 32 50Z"), [("M32 36V59",4)], K=C(32,23,6))
icon("yanney_tower", P("M20 6H44V20H20Z")+P("M16 20H48V25H16Z"), [("M23 25L15 58",4),("M41 25L49 58",4),("M21 36L46 48",3),("M43 36L18 48",3)], [("M28 11V16M36 11V16",3)])
icon("yanney_amphitheater", R(20,46,24,10,2), [("M8 40A25 25 0 0 1 56 40",5),("M16 40A16.500 16.500 0 0 1 48 40",5),("M24.500 40A8 8 0 0 1 39.500 40",5)])
icon("unk", P("M32 11L62 25L32 39L2 25Z")+P("M15 35L32 43L49 35V46C42 54 22 54 15 46Z"), [("M56 28V45",3.5)])
icon("downtown_kearney", R(6,28,15,29)+R(23,8,18,49)+R(43,20,15,37), D=[("M28 15V20M36 15V20M28 26V31M36 26V31M28 37V42M36 37V42M13 34V39M13 45V50M50 27V32M50 38V43",3.5)])
icon("great_platte_river_road_archway", R(4,14,13,32)+R(47,14,13,32)+P("M4 14L10.500 6L17 14Z")+P("M47 14L53.500 6L60 14Z")+P("M17 20H47V38C40 31 24 31 17 38Z"), [("M4 56H60",4)], [("M24 26H40",3)])
icon("platte_river", "", [("M6 18C14 10 20 10 32 18S50 26 58 18",6),("M6 33C14 25 20 25 32 33S50 41 58 33",6),("M6 48C14 40 20 40 32 48S50 56 58 48",6)])
icon("interstate_80", P("M12 8C20 13 26 12 32 8C38 12 44 13 52 8C60 26 58 46 32 59C6 46 4 26 12 8Z"), D=[("M9 21H55",3),("M24 30A4.500 4.500 0 1 0 24.100 30ZM24 39A5 5 0 1 0 24.100 39Z",3),("M40 30C35 30 35 49 40 49C45 49 45 30 40 30Z",3)])
icon("kearney_high", P("M4 34H60V57H4Z")+P("M20 34L32 24L44 34Z")+P("M33 6L47 11L33 16Z"), [("M32 26V6",3)], [("M12 41V47M20 41V47M44 41V47M52 41V47",3.5)], R(28,43,8,14))
icon("copperfields", R(12,20,30,37,3)+C(18,17,7)+C(28,14,8)+C(38,17,7), [("M42 28H50C54 28 54 46 50 46H42",5)], [("M20 30V49M27 30V49M34 30V49",3)])
icon("brix", P("M18 6H46C48 24 42 34 32 34S16 24 18 6Z")+P("M20 54H44V58H20Z"), [("M32 33V56",4.5)], [("M20 17H44",3)])
icon("the_other_side", P("M6 10H58L32 38Z")+R(19,54,26,4.5), [("M32 36V56",4.5),("M38 20L52 4",3)], K=C(36,21,4.5))
icon("gillies", P("M26 5H38V20C38 25 45 27 45 34V56Q45 59 42 59H22Q19 59 19 56V34C19 27 26 25 26 20Z"), D=[("M26 12H38",3)], K=R(24,37,16,13,1))
icon("centennial_dgc", R(14,8,36,6,2)+P("M12 36H52L47 48H17Z")+R(20,56,24,4), [("M32 5V58",5),("M18 14L28 36M46 14L36 36",2.5)], [("M23 37L25 47M41 37L39 47",2.5)])
icon("cottonmill_dgc", E(38,32,22,10), [("M4 22H18M3 32H12M4 42H18",4)], [("M24 30C30 35 46 35 52 30",3)])
icon("dropzone", C(32,34,25), D=[("M32 18A16 16 0 1 0 32.100 18Z",5)], K=C(32,34,6.5))
icon("big_apple", P("M32 20C24 12 7 16 8 33C9 48 20 60 27 58Q32 56 37 58C44 60 55 48 56 33C57 16 40 12 32 20Z")+P("M35 14C35 6 42 4 48 4C48 11 42 15 35 14Z"), [("M32 20C32 14 30 10 27 7",3.5)], [("M17 34C17 28 20 25 24 24",3.5)])
icon("rv_park", P("M32 9L58 52H6Z"), [("M32 9L27 3M32 9L37 3",3.5),("M4 56H60",4)], K=P("M32 27L43 52H21Z"))
icon("country_club", P("M27 6L52 16L27 27Z")+E(30,54,22,5.5), [("M26 5V54",4.5)], K=E(26,54,7,2))
icon("cope_stadium", P("M6 58C2 30 24 4 58 6C62 34 40 60 6 58Z"), D=[("M22 42L42 22",3.5),("M25 32L32 39M31 26L38 33",3)])
icon("merryman", P("M5 8H37V26C37 38 29 45 21 45S5 38 5 26Z")+P("M41 20H59V38C59 50 51 57 43 57C36 57 30 53 28 48C36 45 41 37 41 28Z"), D=[("M13 28C16 35 26 35 29 28",3.5),("M12 19H17M25 19H30",3.5),("M41 48C44 43 49 43 52 47",3.5),("M47 34H53",3.5)])
icon("kenwood", P("M44 6L58 20L22 56L6 58L8 42Z"), D=[("M37 13L51 27",3.5),("M9 43L21 55",3)], K=P("M6 58L7 50L14 57Z"))
_pent = lambda r,rot: [(32+r*math.cos(math.radians(rot+72*i)),32+r*math.sin(math.radians(rot+72*i))) for i in range(5)]
icon("futsal_court", C(32,32,26), D=[(" ".join(f"M{a[0]:.1f} {a[1]:.1f}L{b[0]:.1f} {b[1]:.1f}" for a,b in zip(_pent(10,-90),_pent(18,-90))),3)],
  K=P("M"+"L".join(f"{x:.1f} {y:.1f}" for x,y in _pent(10,-90))+"Z")+"".join(P(f"M{32+17*math.cos(math.radians(a)):.1f} {32+17*math.sin(math.radians(a)):.1f}L{32+25*math.cos(math.radians(a-17)):.1f} {32+25*math.sin(math.radians(a-17)):.1f}L{32+25*math.cos(math.radians(a+17)):.1f} {32+25*math.sin(math.radians(a+17)):.1f}Z") for a in range(-90,270,72)))
icon("casino", C(32,32,27), D=[(" ".join(f"M{32+20*math.cos(math.radians(a)):.1f} {32+20*math.sin(math.radians(a)):.1f}L{32+27*math.cos(math.radians(a)):.1f} {32+27*math.sin(math.radians(a)):.1f}" for a in range(0,360,45)),7)], K=P("M32 17C38 25 45 28 45 35C45 41 37 42 34 38L37 46H27L30 38C27 42 19 41 19 35C19 28 26 25 32 17Z"))
icon("centennial_pool", C(47,22,7), [("M10 34L28 18L42 34",7),("M4 44C11 38 17 38 23 44S37 50 43 44S55 38 60 44",4.5),("M4 55C11 49 17 49 23 55S37 61 43 55S55 49 60 55",4.5)])
_sf=[]
for a in range(0,180,60):
    c,s=math.cos(math.radians(a+90)),math.sin(math.radians(a+90)); _sf.append((f"M{32-26*c:.1f} {32-26*s:.1f}L{32+26*c:.1f} {32+26*s:.1f}",5))
for a in range(0,360,60):
    t=math.radians(a+90); bx,by=32+15*math.cos(t),32+15*math.sin(t)
    for o in (-45,45):
        u=t+math.radians(o); _sf.append((f"M{bx:.1f} {by:.1f}L{bx+9*math.cos(u):.1f} {by+9*math.sin(u):.1f}",3.8))
icon("chillers_hq", "", _sf)
icon("yanney_erc", P("M56 7C60 38 44 54 22 48C10 34 26 12 56 7Z"), [("M22 48L8 58",4.5)], [("M22 48C30 40 38 30 46 18",3),("M30 40V28M31 39L44 38",2.5)])
icon("yanney_splashground", R(22,52,20,7,2)+P("M12 38C8 44 8 48 12 48S16 44 12 38Z")+P("M52 38C48 44 48 48 52 48S56 44 52 38Z"), [("M32 52V10",5),("M30 52C28 26 22 18 12 28",4.5),("M34 52C36 26 42 18 52 28",4.5)])
icon("collection_point", R(3,16,35,30,2)+P("M41 25H52L61 36V46H41Z")+C(15,49,7.5)+C(49,49,7.5), D=[("M15 41.500A7.500 7.500 0 1 0 15.100 41.500ZM49 41.500A7.500 7.500 0 1 0 49.100 41.500Z",2.5)], K=P("M45 29H51L56 36H45Z")+C(15,49,2.5)+C(49,49,2.5))
icon("coop_elevator", R(5,24,15,34)+R(22,24,15,34)+R(41,8,17,50)+P("M5 24A7.500 7.500 0 0 1 20 24Z")+P("M22 24A7.500 7.500 0 0 1 37 24Z")+R(18,8,26,6), D=[("M46 16H53M46 24H53",3)], K=R(45,46,9,12))
icon("sweet_sensations", P("M8 14C12 26 20 30 28 36C36 42 44 46 58 47C62 48 61 56 58 56H40C30 54 24 44 15 38L13 58H8C8 44 4 26 8 14Z"))
icon("poi_00", R(12,18,40,8,4)+R(10,28,44,8,4)+R(12,38,40,8,4)+P("M4 49H60C58 56 54 58 48 58H16C10 58 6 56 4 49Z")+R(26,10,12,9,2), D=[("M38 26V34",3.5)])
icon("poi_01", P("M4 18Q4 12 10 12H46C54 12 56 20 56 28V44H4Z")+C(22,47,7), [("M56 42H62",4)], [("M22 40A7 7 0 1 0 22.100 40Z",2.5),("M4 34H33M46 34H56",2.5)], R(9,19,14,9,1)+R(35,19,10,23,1)+C(22,47,2.3))
icon("poi_02", R(9,7,28,51,3)+R(5,55,36,5), [("M37 34H42C46 34 44 50 49 50S54 46 54 40V22L46 13",4)], K=R(14,13,18,14,1))
icon("poi_03", P("M18 4H46L40 24H24Z")+P(star(32,42,19,8.5)), D=[("M28 5L30 20M36 5L34 20",3)])
icon("poi_04", '<g transform="rotate(-45 32 32)">'+R(4,20,56,24,12)+'</g>', D=[("M23.500 23.500L40.500 40.500",3.5),("M39 17C42 14 45 14 48 16",3)])
icon("poi_05", P("M12 16H60L54 40H19Z")+C(24,53,5.5)+C(48,53,5.5), [("M3 8H10L19 44H54",4.5)], [("M27 17L29 39M38 17V39M49 17L46 39M15 27H57",2.5)])
icon("poi_06", P("M8 28C8 6 56 6 56 28Z")+P("M6 32H58L52 40L45 34L38 41L30 34L22 41L14 34L10 38Z")+P("M8 44H56C56 54 52 56 48 56H16C12 56 8 54 8 44Z"), D=[("M22 19L24 18M32 15H34M42 19L44 20",3.5)])
icon("poi_07", P("M32 6L58 21H6Z")+R(6,52,52,6)+R(11,25,8,24)+R(28,25,8,24)+R(45,25,8,24), K=C(32,15.5,3))
icon("poi_08", E(14,28,6,8)+E(26,16,6.5,8.5)+E(40,16,6.5,8.5)+E(51,28,6,8)+P("M32 30C42 30 50 44 47 52C44 59 37 54 32.500 54S21 59 18 52C15 44 23 30 32 30Z"))
icon("poi_09", P("M15 40H49L45 59H19Z")+P("M31 28C18 30 10 22 9 11C22 9 31 16 31 28Z")+P("M33 22C33 10 42 5 55 6C55 18 46 25 33 22Z"), [("M32 40V20",4)], [("M16 46H48",3)])
icon("poi_10", P("M32 20C39 20 41 28 40 36L37 50H27L24 36C23 28 25 20 32 20Z")+P("M27 50H37L44 60H20Z")+P("M12 22C2 16 6 4 14 4L13 12L20 6C24 14 20 22 12 22Z")+P("M52 22C62 16 58 4 50 4L51 12L44 6C40 14 44 22 52 22Z"), [("M14 20C15 28 20 30 26 30M50 20C49 28 44 30 38 30",4),("M25 38L13 42M26 44L15 51M39 38L51 42M38 44L49 51",3)], [("M26 37H38M27 43H37",2.5)])
icon("poi_11", P("M13 28C24 35 40 35 51 28L46 59H18Z")+R(14,11,6,22)+R(22.5,5,6,28)+R(31,9,6,24)+R(39.5,4,6,28)+R(46,13,5.5,17), D=[("M13 28C24 35 40 35 51 28",3.5)])
icon("poi_12", P("M30 5V42H8Z")+P("M35 13L54 42H35Z")+P("M5 46H59L51 58H13Z"))
icon("poi_13", P("M42 5C52 8 54 22 50 34H45V58H40V5Z")+P("M12 5V20C12 26 15 28 18 29V58H24V29C27 28 30 26 30 20V5H26V18H23V5H19V18H16V5Z"))

def svg(id):
    F, L, D, K = I[id]
    s = '<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="-3 -3 70 70">'
    s += f'<g fill="#14110c" stroke="#14110c" stroke-width="6" stroke-linejoin="round" stroke-linecap="round">{F}</g>'
    for d, w in L: s += f'<path d="{d}" fill="none" stroke="#14110c" stroke-width="{w+6}" stroke-linejoin="round" stroke-linecap="round"/>'
    s += f'<g fill="#ffffff">{F}</g>'
    for d, w in L: s += f'<path d="{d}" fill="none" stroke="#ffffff" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
    s += f'<g fill="#14110c">{K}</g>'
    for d, w in D: s += f'<path d="{d}" fill="none" stroke="#14110c" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>'
    return s + '</svg>\n'

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for k in I: open(os.path.join(out, k + ".svg"), "w").write(svg(k))
    print(len(I), "icons")
