extends RefCounted
# Do not deserialize objects. Each save type owns its schema and path.
var a={}
var message=""
func valid(_data):
 return false
func read_file(path):
 if not FileAccess.file_exists(path):return {}
 var f=FileAccess.open(path,FileAccess.READ)
 if not f or f.get_length()<8 or f.get_length()>65536:return {}
 var d=f.get_var(false)
 f.close()
 return d if valid(d) else {}
func save(path):
 if not valid(a):return false
 var temp=path+".pending"
 var parent=ProjectSettings.globalize_path(path.get_base_dir())
 if DirAccess.make_dir_recursive_absolute(parent)!=OK:return false
 var f=FileAccess.open(temp,FileAccess.WRITE)
 if not f:return false
 f.store_var(a,false)
 f.close()
 if read_file(temp)!=a:return false
 var absolute=ProjectSettings.globalize_path(path)
 var backup=absolute+".bak"
 if not read_file(path).is_empty():
  if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup)!=OK:return false
  if DirAccess.rename_absolute(absolute,backup)!=OK:return false
 return DirAccess.rename_absolute(ProjectSettings.globalize_path(temp),absolute)==OK
