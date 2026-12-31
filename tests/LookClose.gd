extends SceneTree
# Close.gd -- out.png cols cell_h metres  item;item...   item = layers(,)|state|t|yawdeg|row kind|size|cut   camera level
var live; var items=[]; var args; var n=0; var cam
func _initialize():
	args=OS.get_cmdline_user_args()
	var w=WorldEnvironment.new(); w.environment=Environment.new(); w.environment.background_mode=1; w.environment.background_color=Color("6a625c"); w.environment.ambient_light_source=2; w.environment.ambient_light_color=Color.WHITE; w.environment.ambient_light_energy=.75; root.add_child(w)
	var sun=DirectionalLight3D.new(); sun.rotation_degrees=Vector3(-50,-35,0); sun.light_energy=.8; root.add_child(sun)
	cam=Camera3D.new(); cam.projection=1; root.add_child(cam)
	root.msaa_3d=2
	live=load("res://render/hero/LiveFigures.gd").new(); root.add_child(live)
	live.ready.connect(func(): live._lean=Basis.IDENTITY; for m in live._shaders: m.set_shader_parameter("upright",Basis.IDENTITY); m.set_shader_parameter("leaned",Basis.IDENTITY); m.set_shader_parameter("unleaned",Basis.IDENTITY))
	for s in args[4].split(";"): items.append(s.split("|"))
func _process(d):
	var cols=int(args[1]); var tall=float(args[3]); var up=float(args[5]) if args.size()>5 else 0.0; var rows=ceili(items.size()/float(cols)); var sz=Vector2(root.size); cam.size=tall*rows; cam.position=Vector3(0,0,20); var wide=tall*rows*sz.x/sz.y/cols
	var pal=load("res://render/hero/Palettes.gd"); live.begin()
	for i in items.size():
		var it=items[i]; var l:Array[String]=[]; l.assign(it[0].split(","))
		var row=pal.hero_row({"skin":int(it[4].substr(1)),"hair":int(it[4].substr(1)),"cloth":int(it[4].substr(1)),"trim":int(it[4].substr(1)),"body":"body_tunic"}) if it[4].begins_with("h") else pal.foe_row(it[4],0)
		var y=deg_to_rad(float(it[3])); var o={}
		if it.size()>6: o["cut"]=it[6]
		if it.size()>7: o["mood"]=it[7]
		live.add(i,l,row,Vector3((i%cols-cols/2.0+.5)*wide,tall*(rows/2.0-1-i/cols+0.04)-up,0),it[1],float(it[2]),Vector2(sin(y),cos(y)),d,0,0,0,float(it[5]),o)
	live.finish(d); n+=1
	if n>25: root.get_texture().get_image().save_png(args[0]); return true
	return false
