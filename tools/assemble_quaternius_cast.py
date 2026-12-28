import bpy,bmesh,math,os,sys,numpy as np
from mathutils import Vector
P=os.environ.get('DAVID_ASSET_WORKDIR','')
if not P or not os.path.isdir(P):
 raise RuntimeError('Set DAVID_ASSET_WORKDIR to the prepared asset directory')
os.makedirs(P+'/output',exist_ok=True)
name=sys.argv[sys.argv.index('--')+1]
cfg={
 'David':('Male',['Hair_SimpleParted'],(0.23,0.16,0.11),(0.96,0.88,0.74),True,1024),
 'Brother':('Male',['Hair_Buzzed'],(0.24,0.17,0.10),(0.67,0.83,0.74),False,512),
 'Isaie':('Male',['Hair_SimpleParted','Hair_Beard'],(0.65,0.59,0.49),(0.82,0.65,0.48),False,512),
 'Samuel':('Male',['Hair_Long','Hair_Beard'],(0.84,0.82,0.77),(0.82,0.88,1.00),False,512),
 'Villager':('Male',['Hair_Buzzed'],(0.16,0.11,0.08),(0.89,0.72,0.53),False,512),
 'Villageoise':('Female',['Hair_Buns'],(0.22,0.14,0.10),(0.75,0.82,0.95),False,512)
}[name]
sex,hairs,hair_tint,cloth_tint,youth,res=cfg
bpy.ops.wm.read_factory_settings(use_empty=True)
def load(path):
 before=set(bpy.data.objects)
 bpy.ops.import_scene.gltf(filepath=P+'/'+path)
 objs=list(set(bpy.data.objects)-before)
 arm=next(x for x in objs if x.type=='ARMATURE')
 meshes=[x for x in objs if x.type=='MESH' and any(m.type=='ARMATURE' for m in x.modifiers)]
 return arm,meshes,objs
arm,clothes,objs=load('outfit/'+sex+'_Peasant.gltf')
arm.name='CharacterRig'
base,bmeshes,bobjs=load('base/Superhero_'+sex+'_FullBody.gltf')
def transfer(obj,src,trim=False):
 if trim:
  if obj.data.shape_keys: obj.shape_key_clear()
  neck=src.data.bones['neck_01'].head_local.z
  elbow=abs(src.data.bones['lowerarm_l'].head_local.x)
  bm=bmesh.new();bm.from_mesh(obj.data)
  bmesh.ops.delete(bm,geom=[v for v in bm.verts if not ((v.co.z>=neck-.005 and abs(v.co.x)<.17) or (sex=='Male' and abs(v.co.x)>=elbow+.025 and v.co.z>1.17))],context='VERTS')
  bm.to_mesh(obj.data);bm.free()
 for v in obj.data.vertices:
  acc=Vector((0,0,0));total=0
  for g in v.groups:
   n=obj.vertex_groups[g.group].name
   a=src.data.bones.get(n);b=arm.data.bones.get(n)
   if a and b and g.weight>0:
    acc+=(b.matrix_local@a.matrix_local.inverted()@v.co)*g.weight; total+=g.weight
  if total>0:v.co=acc/total
 obj.parent=arm
 for m in obj.modifiers:
  if m.type=='ARMATURE':m.object=arm
for obj in bmeshes:transfer(obj,base,'superhero' in obj.name.lower())
for o in bobjs:
 if o not in bmeshes and o.name in bpy.data.objects:bpy.data.objects.remove(o,do_unlink=True)
hmeshes=[]
for hair_name in hairs:
 hair,hm,ho=load('hair/'+hair_name+'.gltf')
 for o in hm:transfer(o,hair)
 hmeshes+=hm
 for o in ho:
  if o not in hm and o.name in bpy.data.objects:bpy.data.objects.remove(o,do_unlink=True)
meshes=clothes+bmeshes+hmeshes
if youth:
 # Art-directed proportions, not a reconstruction of historical appearance.
 def youth_map(v):
  x,y,z=v
  head_weight=min(1,max(0,(z-1.48)/.12))
  width=.86+.19*head_weight
  # Shorter legs and torso while retaining a proportionally larger head.
  zz=z*.86 if z<.96 else .96*.86+(z-.96)*.92
  zz+=max(0,z-1.60)*.14
  yy=y*(.94+.08*head_weight)
  return Vector((x*width,yy,zz))
 for o in meshes:
  # Source outfit has optional morphs not used; remove before remapping.
  if o.data.shape_keys:o.shape_key_clear()
  for v in o.data.vertices:v.co=youth_map(v.co)
 bpy.context.view_layer.objects.active=arm
 arm.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 bones=arm.data.edit_bones
 mapped={b.name:(youth_map(b.head),youth_map(b.tail),b.roll) for b in bones}
 for b in bones:b.use_connect=False
 for b in bones:
  h,t,r=mapped[b.name];b.head=h;b.tail=t;b.roll=r
 bpy.ops.object.mode_set(mode='OBJECT')
source,smeshes,sobjs=load('anim/UAL1_Standard.glb')
wanted=['Idle_Loop','Walk_Loop','Jog_Fwd_Loop','Idle_Talking_Loop','Interact','PickUp_Table'] if youth else ['Idle_Loop','Walk_Loop','Idle_Talking_Loop','Interact']
actions={n:next(a for a in bpy.data.actions if a.name==n+'_Armature') for n in wanted}
scene=bpy.context.scene;scene.render.fps=24
source.animation_data_clear();source.animation_data_create()
arm.animation_data_create();results={}
for n,action in actions.items():
 source.animation_data.action=action
 result=bpy.data.actions.new(n+'_Character');results[n]=result
 arm.animation_data.action=result
 start,end=map(int,action.frame_range)
 for frame in sorted(set(list(range(start,end+1,2))+[end])):
  scene.frame_set(frame)
  for b in arm.pose.bones:
   s=source.pose.bones.get(b.name)
   if not s:continue
   q=s.matrix_basis.to_quaternion()
   orient=b.bone.matrix_local.to_quaternion().inverted() @ s.bone.matrix_local.to_quaternion()
   b.rotation_mode='QUATERNION'
   b.rotation_quaternion=orient@q@orient.inverted()
   b.location=orient@s.matrix_basis.to_translation()*(.88 if youth else 1.0) if b.name=='pelvis' else Vector((0,0,0))
   b.rotation_quaternion.normalize()
   b.keyframe_insert(data_path='rotation_quaternion', frame=frame-start+1,group=b.name)
   if b.name=='pelvis':b.keyframe_insert(data_path='location',frame=frame-start+1,group=b.name)
 arm.animation_data.action=None
 track=arm.animation_data.nla_tracks.new();track.name=n
 track.strips.new(n,1,result);track.mute=False
source.animation_data_clear()
for o in sobjs:
 if o.name in bpy.data.objects:bpy.data.objects.remove(o,do_unlink=True)
if youth:
 # Wooden crook: generated original mesh rigidly skinned to the right hand.
 for tr in arm.animation_data.nla_tracks:tr.mute=True
 arm.animation_data.action=results['Idle_Loop'];scene.frame_set(12)
 hand=arm.pose.bones['hand_r'];grip=hand.head + (hand.tail-hand.head)*.65
 grip.y-=.028
 grip.x-=.012
 bind=hand.bone.matrix_local @ hand.matrix.inverted()
 points=[Vector((grip.x,grip.y,.03)),Vector((grip.x,grip.y,grip.z)),Vector((grip.x,grip.y,1.45)),Vector((grip.x+.045,grip.y,1.53)),Vector((grip.x+.12,grip.y,1.54)),Vector((grip.x+.16,grip.y,1.48))]
 vs=[];fs=[];N=8
 for j,p in enumerate(points):
  t=(points[min(j+1,len(points)-1)]-points[max(j-1,0)]).normalized()
  a=t.cross(Vector((0,1,0))).normalized();b=t.cross(a).normalized()
  for i in range(N):
   th=2*math.pi*i/N;vs.append(bind@(p+(a*math.cos(th)+b*math.sin(th))*.023))
 for j in range(len(points)-1):
  for i in range(N):fs.append((j*N+i,j*N+(i+1)%N,(j+1)*N+(i+1)%N,(j+1)*N+i))
 fs.extend([tuple(reversed(range(N))),tuple((len(points)-1)*N+i for i in range(N))])
 m=bpy.data.meshes.new('CrookMesh');m.from_pydata(vs,[],fs);m.update()
 o=bpy.data.objects.new('ShepherdCrook',m);scene.collection.objects.link(o);o.parent=arm
 mat=bpy.data.materials.new('Olivewood');mat.use_nodes=True;bs=mat.node_tree.nodes.get('Principled BSDF');bs.inputs['Base Color'].default_value=(.24,.095,.028,1);bs.inputs['Roughness'].default_value=.82;m.materials.append(mat)
 g=o.vertex_groups.new(name='hand_r');g.add(list(range(len(vs))),1.0,'REPLACE')
 mod=o.modifiers.new('Skin','ARMATURE');mod.object=arm
 meshes.append(o)
 arm.animation_data.action=None
 for tr in arm.animation_data.nla_tracks:tr.mute=False
# Texture palette adjustments. Each source loaded only in a clean Blender invocation.
for img in bpy.data.images:
 if img.size[0]>res or img.size[1]>res:
  ratio=res/max(img.size);img.scale(int(img.size[0]*ratio),int(img.size[1]*ratio))
 if img.size[0]>0:
  tint=None
  if 'hair' in img.name.lower() and 'basecolor' in img.name.lower():tint=hair_tint
  if 'peasant' in img.name.lower() and 'basecolor' in img.name.lower():tint=cloth_tint
  if tint:
   a=np.empty(len(img.pixels),dtype=np.float32);img.pixels.foreach_get(a);a=a.reshape(-1,4);a[:,:3]*=tint;img.pixels.foreach_set(a.ravel());img.update()
  try:img.pack()
  except:pass
bpy.ops.object.select_all(action='DESELECT')
arm.select_set(True)
for obj in meshes:obj.select_set(True)
bpy.context.view_layer.objects.active=arm
file=P+'/output/'+('David_Prototype' if name=='David' else name)+'.glb'
bpy.ops.export_scene.gltf(filepath=file,export_format='GLB',use_selection=True,export_animations=True,export_animation_mode='NLA_TRACKS',export_morph=False)
print('OUTPUT',file,os.path.getsize(file))
