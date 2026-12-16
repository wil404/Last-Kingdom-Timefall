extends RefCounted
const B=preload("res://balance.gd")
const VERSION=1
var prefix="user://"
var failed=false

func defaults():
	var levels={}
	for id in B.FIRST: levels[id]=1
	return {"levels":levels,"spec":{},"shards":0,"known":[],"badges":[],"runs":0,"wins":0,"paid":[],"best":{},"total":{},"lang":0,"options":[80,45,75,70,0,1,1,1,1,1,1,1,0,0],"keys":[KEY_W,KEY_S,KEY_A,KEY_D,KEY_SPACE,KEY_H,KEY_F]}

func read_one(path):
	if not FileAccess.file_exists(path): return null
	var f=FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<36 or f.get_length()>32000000: return null
	if f.get_32()!=VERSION: return null
	var expected=f.get_buffer(32)
	var bytes=f.get_buffer(f.get_length()-36)
	if checksum(bytes)!=expected: return null
	var result=bytes_to_var(bytes)
	return result if result is Dictionary else null

func checksum(bytes):
	var hash_ctx=HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(bytes)
	return hash_ctx.finish()

func read_slot(slot,fallback=null):
	for suffix in ["",".new",".bak"]:
		var data=read_one(prefix+slot+suffix)
		if data!=null: return data
	return fallback

func save(slot,data):
	var path=prefix+slot
	var bytes=var_to_bytes(data)
	var f=FileAccess.open(path+".new",FileAccess.WRITE)
	failed=true
	if not f: return false
	f.store_32(VERSION)
	f.store_buffer(checksum(bytes))
	f.store_buffer(bytes)
	f.close()
	if read_one(path+".new")==null: return false
	if read_one(path)!=null:
		if DirAccess.copy_absolute(path,path+".bak")!=OK: return false
	if DirAccess.rename_absolute(path+".new",path)!=OK: return false
	if not FileAccess.file_exists(path+".bak"): DirAccess.copy_absolute(path,path+".bak")
	failed=false
	return true

func current(profile):
	var data=read_slot("run",{})
	if data.has("uid") and data.uid not in profile.paid and not data.result: return data
	return null
