extends SceneTree

# Compare every runtime script in the Android package with the desktop pack.
# Pass the source list explicitly to catch a file missing on ALL platforms.
func _initialize():
 var args=OS.get_cmdline_user_args()
 if args.size()<3 or not ProjectSettings.load_resource_pack(args[0]):
  push_error("Expected a desktop PCK, an APK and the list of runtime scripts")
  quit(1)
  return
 var apk=ZIPReader.new()
 if apk.open(args[1])!=OK:
  push_error("Cannot read APK")
  quit(1)
  return
 var matched=0
 var failed=false
 for i in range(2,args.size()):
  var entry=args[i].trim_prefix("game/")+"c"
  var desktop=FileAccess.get_file_as_bytes("res://"+entry)
  var android=apk.read_file("assets/"+entry)
  if desktop.is_empty() or desktop!=android:
   push_error("Missing or mismatched bytecode in "+entry)
   failed=true
  else:matched+=1
 for entry in apk.get_files():
  if entry.begins_with("assets/tests/"):
   push_error("Test packaged as runtime content: "+entry)
   failed=true
 apk.close()
 print("Identical runtime scripts ",matched,"/",args.size()-2)
 quit(int(failed))
