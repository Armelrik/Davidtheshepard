"""Generate the original Melrik Studio David low-poly articulated mesh parts.

No network, dependencies or external assets. Coordinates are local to the
unchanged Godot animation pivots; metres, Y up, face towards -Z.
Run from project root with: python3 tools/generate_david_model.py
"""
from pathlib import Path
from math import sin, cos, pi, sqrt

OUT = Path(__file__).resolve().parents[1] / "assets/models/david"
OUT.mkdir(parents=True, exist_ok=True)
PALETTE = {
    "Skin": (0.63, 0.39, 0.245),
    "SkinWarm": (0.74, 0.47, 0.31),
    "EarInner": (0.50, 0.255, 0.173),
    "Hair": (0.18, 0.105, 0.072),
    "HairLight": (0.255, 0.148, 0.085),
    "Linen": (0.82, 0.685, 0.465),
    "LinenShade": (0.67, 0.50, 0.31),
    "Embroidered": (0.72, 0.39, 0.21),
    "Teal": (0.18, 0.40, 0.39),
    "TealLight": (0.33, 0.55, 0.50),
    "Leather": (0.32, 0.19, 0.12),
    "Ochre": (0.61, 0.40, 0.20),
    "Bronze": (0.74, 0.56, 0.28),
    "White": (0.95, 0.88, 0.73),
    "Eye": (0.13, 0.073, 0.042),
    "Pupil": (0.055, 0.041, 0.034),
    "Mouth": (0.33, 0.13, 0.09),
    "Wood": (0.44, 0.25, 0.13),
    "WoodLight": (0.61, 0.37, 0.175),
}

class Mesh:
    def __init__(self):
        self.vertices = []
        self.faces = []

    def verts(self, points):
        first = len(self.vertices) + 1
        self.vertices.extend(points)
        return list(range(first, first + len(points)))

    def face(self, ids, mat):
        self.faces.append((ids, mat))

    def loft(self, rings, mat, sides=12, fold=0, cap=True):
        """Asymmetric horizontal cross sections: (y, rx, rz, cx, cz)."""
        ids = []
        for i, (y, rx, rz, cx, cz) in enumerate(rings):
            points = []
            for j in range(sides):
                a = 2*pi*j/sides
                w = 1 + fold*(sin(3*a + .4*i) + .4*cos(5*a))
                points.append((cx+rx*w*cos(a), y, cz+rz*w*sin(a)))
            ids.append(self.verts(points))
        for i in range(len(ids)-1):
            for j in range(sides):
                k = (j+1)%sides
                self.face([ids[i][j],ids[i+1][j],ids[i+1][k],ids[i][k]],mat)
        if cap:
            self.face(ids[0],mat)
            self.face(list(reversed(ids[-1])),mat)

    def ellipsoid(self, center, radii, mat, sides=10, steps=6, tilt=0):
        """Faceted organic volume; optional rotation about Z."""
        cx,cy,cz = center
        rx,ry,rz = radii
        rings=[]
        for i in range(1,steps):
            a=-pi/2+pi*i/steps
            row=[]
            for j in range(sides):
                b=2*pi*j/sides
                x,y,z=rx*cos(a)*cos(b),ry*sin(a),rz*cos(a)*sin(b)
                row.append((cx+x*cos(tilt)-y*sin(tilt),cy+x*sin(tilt)+y*cos(tilt),cz+z))
            rings.append(self.verts(row))
        bot=self.verts([(cx+ry*sin(tilt),cy-ry*cos(tilt),cz)])[0]
        top=self.verts([(cx-ry*sin(tilt),cy+ry*cos(tilt),cz)])[0]
        for j in range(sides):
            k=(j+1)%sides
            self.face([bot,rings[0][j],rings[0][k]],mat)
            self.face([top,rings[-1][k],rings[-1][j]],mat)
        for i in range(len(rings)-1):
            for j in range(sides):
                k=(j+1)%sides
                self.face([rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k]],mat)

    def tube(self, points, radii, mat, sides=8):
        """Tube around a polyline. All bends are in the XY plane."""
        ids=[]
        for i, p in enumerate(points):
            a=points[max(0,i-1)]
            b=points[min(len(points)-1,i+1)]
            dx,dy=b[0]-a[0],b[1]-a[1]
            n=sqrt(dx*dx+dy*dy)
            # Direction in XY, plus local outward Z basis.
            px,py=dy/n,-dx/n
            r=radii[i] if isinstance(radii, list) else radii
            ids.append(self.verts([(p[0]+px*r*cos(j*2*pi/sides),p[1]+py*r*cos(j*2*pi/sides),p[2]+r*sin(j*2*pi/sides)) for j in range(sides)]))
        for i in range(len(ids)-1):
            for j in range(sides):
                k=(j+1)%sides
                self.face([ids[i][j],ids[i+1][j],ids[i+1][k],ids[i][k]],mat)
        self.face(ids[0],mat)
        self.face(list(reversed(ids[-1])),mat)

    def ribbon(self, stations, mat):
        """Draped fabric with an overlapping rolled seam: x,y,z,width."""
        ids=[]
        for x,y,z,w in stations:
            ids.append(self.verts([(x-w/2,y,z),(x-w*.1,y,z-.012),(x+w/2,y,z)]))
        for i in range(len(ids)-1):
            for j in range(2):
                face=[ids[i][j],ids[i+1][j],ids[i+1][j+1],ids[i][j+1]]
                self.face(face,mat)
                self.face(list(reversed(face)),mat)

    def save(self,name):
        with (OUT/f"{name}.obj").open("w") as f:
            f.write("# Melrik Studio - original procedural artisan mesh\nmtllib david.mtl\n")
            f.write(f"o {name}\n")
            for x,y,z in self.vertices:
                f.write(f"v {x:.5f} {y:.5f} {z:.5f}\n")
            f.write("s off\n")
            # OBJ importer triangulates polygonal faces. Fan only convex
            # quads/caps, explicit deterministic triangles for mobile.
            for mat in PALETTE:
                matches=[ids for ids,m in self.faces if m==mat]
                if not matches: continue
                f.write(f"usemtl {mat}\n")
                for ids in matches:
                    for j in range(1,len(ids)-1):
                        f.write(f"f {ids[0]} {ids[j]} {ids[j+1]}\n")
        return len(self.vertices),sum(len(f)-2 for f,_ in self.faces)


def make_head():
    m=Mesh()
    # Jaw, cheeks, brow, forehead. The nose and ears are separate sculpted
    # volumes rather than flat drawn details.
    m.loft([
        (.025,.102,.107,0,-.013),(.069,.15,.142,0,-.008),
        (.13,.193,.18,0,-.009),(.225,.216,.204,0,.005),
        (.315,.209,.198,0,.012),(.38,.178,.166,0,.025),
        (.419,.105,.104,0,.027)],"Skin",16)
    m.ellipsoid((0,.199,-.207),(.054,.075,.058),"SkinWarm",10,5)
    m.ellipsoid((0,.169,-.239),(.060,.033,.036),"SkinWarm",10,4)
    for sign in (-1,1):
        m.ellipsoid((sign*.207,.19,.012),(.047,.075,.047),"Skin",10,5,sign*-.12)
        m.ellipsoid((sign*.231,.192,-.014),(.020,.044,.024),"EarInner",8,4)
        # Eye whites read from close range; larger irises and tiny catchlight
        # are deliberate family-friendly proportions.
        ex=sign*.089
        m.ellipsoid((ex,.244,-.187),(.063,.034,.024),"White",12,5,sign*.08)
        m.ellipsoid((ex-sign*.002,.244,-.209),(.031,.029,.012),"Eye",10,5)
        m.ellipsoid((ex-sign*.002,.244,-.219),(.018,.021,.005),"Pupil",8,4)
        m.ellipsoid((ex-.008,.257,-.224),(.008,.009,.003),"White",6,4)
        m.tube([(sign*.045,.292,-.195),(sign*.082,.300,-.199),(sign*.125,.305,-.188),(sign*.149,.289,-.173)],
               [.009,.014,.013,.008],"Hair",6)
    m.tube([(-.056,.116,-.172),(-.029,.106,-.189),(0,.105,-.196),(.032,.107,-.188),(.059,.121,-.171)],
           [.004,.007,.007,.007,.004],"Mouth",6)
    # Continuous sculpted hair cap with a higher forehead and lower nape.
    cap=[]
    for r in range(4):
        row=[]
        for j in range(20):
            a=2*pi*j/20
            front=max(0,-sin(a))
            y0=.225+.12*front+.024*cos(3*a+.6)
            t=r/3
            rad=1-.6*t*t
            row.append((.223*cos(a)*rad,y0+( .48-y0)*t,.025+.202*sin(a)*rad))
        cap.append(m.verts(row))
    for i in range(3):
        for j in range(20):
            k=(j+1)%20
            m.face([cap[i][j],cap[i+1][j],cap[i+1][k],cap[i][k]],"Hair")
    m.face(list(reversed(cap[-1])),"Hair")
    # Sculpted uneven locks follow the cap, not evenly spaced perfect spheres.
    locks=[(-.153,.35,-.118,.083,.080,.072,-.35),
           (-.080,.385,-.155,.10,.079,.063,-.50),
           (.021,.398,-.167,.098,.077,.064,-.62),
           (.119,.367,-.133,.096,.073,.065,-.7),
           (.182,.327,-.058,.061,.092,.057,.12),
           (-.174,.321,-.048,.052,.086,.061,-.12),
           (-.128,.444,.013,.096,.065,.102,-.55),
           (.015,.462,.009,.105,.063,.112,-.35),
           (.145,.425,.036,.082,.08,.105,-.52),
           (-.112,.349,.161,.1,.093,.076,-.26),
           (.025,.365,.195,.105,.091,.061,.3),
           (.143,.325,.143,.078,.084,.076,.22)]
    for i,(x,y,z,rx,ry,rz,rot) in enumerate(locks):
        m.ellipsoid((x,y,z),(rx,ry,rz),"HairLight" if i%4==1 else "Hair",9,5,rot)
    return m

def make_torso():
    m=Mesh()
    m.loft([
        (.62,.335,.207,0,0),(.66,.32,.196,0,.003),
        (.79,.234,.171,0,0),(.91,.219,.164,0,.007),
        (1.10,.248,.18,0,.01),(1.24,.275,.155,0,.015),
        (1.31,.215,.133,0,.02),(1.355,.105,.092,0,.018)],
        "Linen",16,.034)
    m.loft([(.628,.339,.212,0,0),(.659,.327,.205,0,0),(.678,.313,.197,0,.003)],
           "Embroidered",16,.037)
    m.loft([(.755,.257,.185,0,.005),(.79,.247,.184,0,.003),(.83,.232,.174,0,.001)],
           "Leather",16,.015)
    m.ellipsoid((0,.79,-.19),(.072,.048,.025),"Bronze",8,5)
    m.ellipsoid((0,1.365,.012),(.086,.098,.084),"Skin",10,5)
    # A handwoven teal mantle drapes over the left shoulder, front and back.
    m.ribbon([(-.239,1.293,-.095,.177),(-.174,1.222,-.166,.177),(-.084,1.11,-.198,.174),
              (.019,.998,-.187,.158),(.119,.887,-.181,.14),(.182,.803,-.157,.112)],"Teal")
    m.ribbon([(-.239,1.293,-.095,.024),(-.174,1.222,-.178,.024),(-.084,1.11,-.21,.024),
              (.019,.998,-.2,.024),(.119,.887,-.194,.024),(.182,.803,-.17,.024)],"TealLight")
    m.ribbon([(-.239,1.293,-.095,.177),(-.237,1.326,.025,.184),(-.216,1.288,.142,.19),
              (-.125,1.18,.18,.18),(-.025,1.04,.205,.164),(.079,.91,.186,.152),(.173,.798,.157,.12)],"Teal")
    # A silk-like trim and hanging cloth ends distinguish the rear silhouette.
    m.ribbon([(.15,.826,.181,.137),(.095,.729,.232,.145),(.061,.59,.254,.128),(.011,.48,.235,.107)],"TealLight")
    m.ribbon([(.15,.826,.194,.090),(.095,.729,.245,.099),(.061,.59,.265,.085),(.011,.48,.247,.066)],"Teal")
    # Small shepherd's leather pouch, rounded flap and brass clasp.
    m.loft([(.681,.048,.035,.28,.10),(.72,.098,.07,.29,.12),(.85,.105,.07,.275,.12),(.878,.074,.04,.267,.115)],
           "Ochre",10)
    m.loft([(.835,.105,.071,.275,.12),(.870,.112,.075,.268,.12),(.907,.062,.047,.263,.111)],
           "Leather",10)
    m.ellipsoid((.278,.857,.194),(.022,.021,.014),"Bronze",8,4)
    return m

def make_upper_arm():
    m=Mesh()
    # Local shoulder down to the elbow. Sleeves have a rim rather than
    # floating cylindrical limb segments.
    m.loft([(-.212,.084,.083,0,0),(-.181,.105,.098,0,0),(-.055,.128,.112,0,0),
            (.005,.100,.092,0,0),(.045,.054,.057,0,0)],"Linen",12,.028)
    m.loft([(-.199,.099,.094,0,0),(-.178,.111,.103,0,0)],"Embroidered",12)
    return m

def make_forearm():
    m=Mesh()
    m.loft([(-.191,.046,.048,0,-.008),(-.115,.063,.063,0,-.001),
            (-.042,.078,.071,0,.002),(.012,.065,.063,0,0)],"Skin",12)
    m.ellipsoid((0,-.215,-.01),(.062,.074,.053),"SkinWarm",10,5)
    m.ellipsoid((.044,-.208,-.039),(.027,.042,.027),"SkinWarm",8,4,-.23)
    m.loft([(-.166,.051,.056,0,0),(-.145,.055,.057,0,0)],"Leather",10)
    return m

def make_thigh():
    m=Mesh()
    m.loft([(-.325,.071,.073,0,0),(-.255,.084,.088,0,.006),(-.13,.098,.099,0,0),(.032,.094,.093,0,0)],
           "LinenShade",12)
    return m

def make_shin():
    m=Mesh()
    m.loft([(-.259,.044,.05,0,0),(-.19,.054,.058,0,.008),
            (-.105,.075,.072,0,.016),(.018,.073,.073,0,0)],"Skin",12)
    # Broad soft leather sole, curved toe volume and woven sandal straps.
    m.loft([(-.371,.077,.141,0,-.071),(-.35,.087,.151,0,-.072),(-.328,.088,.146,0,-.073)],
           "Leather",14)
    m.ellipsoid((0,-.304,-.067),(.076,.056,.139),"SkinWarm",12,6)
    m.loft([(-.326,.082,.037,0,-.145),(-.292,.078,.041,0,-.146),(-.278,.054,.036,0,-.143)],
           "Ochre",10)
    m.loft([(-.277,.06,.062,0,0),(-.248,.064,.065,0,0)],"Leather",12)
    m.tube([(-.066,-.32,-.1),(-.03,-.263,-.063),(.034,-.267,-.017),(.066,-.32,-.007)],.012,"Leather",6)
    return m

def make_staff():
    m=Mesh()
    # Crooked wood with tapered stem and shepherd's hook; coordinates are
    # relative to the same elbow that held the original straight staff.
    pts=[(.065,-.859,-.076),(.079,-.47,-.079),(.066,-.2,-.08),(.072,.16,-.079),
         (.072,.46,-.08),(.074,.69,-.079),(.123,.802,-.08),(.224,.824,-.08),(.304,.768,-.08),(.312,.682,-.08)]
    m.tube(pts,[.029,.030,.031,.029,.027,.027,.026,.026,.024,.021],"Wood",9)
    m.tube([(.066,-.263,-.08),(.066,-.208,-.08),(.066,-.15,-.08)],.035,"Leather",10)
    for y in (-.248,-.217,-.186,-.154):
        m.loft([(y,.036,.036,.066,-.08),(y+.009,.036,.036,.066,-.08)],"WoodLight",10)
    return m

if __name__ == "__main__":
    with (OUT/"david.mtl").open("w") as f:
        f.write("# Original Melrik Studio material palette\n")
        for name,(r,g,b) in PALETTE.items():
            f.write(f"newmtl {name}\nKd {r:.4f} {g:.4f} {b:.4f}\nKs 0.04 0.04 0.04\nNs 4\nillum 2\n\n")
    for name,builder in (("head",make_head),("torso",make_torso),("upper_arm",make_upper_arm),
        ("forearm",make_forearm),("thigh",make_thigh),("shin",make_shin),("staff",make_staff)):
        print(name,builder().save(name))
