class_name Parts
extends RefCounted
## Frees what a finished page is made of: a page and its parts hold each other, and a flow that still awaits one of its
## signals holds all that it uses, so that counting references never would.

const OUTLIVE: Array[String] = ["data", "files", "state", "events", "result"] ## They do not hold the page, and may be asked for once more.


static func release(holder: Object) -> void:
	for emitted: Dictionary in holder.get_signal_list():
		for connection: Dictionary in holder.get_signal_connection_list(emitted["name"]):
			holder.disconnect(emitted["name"], connection["callable"])
	for property: Dictionary in holder.get_property_list():
		var name: String = property["name"]
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE or name in OUTLIVE:
			continue
		var held: Variant = holder.get(name)
		if typeof(held) == TYPE_OBJECT and not is_instance_valid(held): # A node that went before its page did.
			continue
		if held is RefCounted:
			holder.set(name, null)
		elif held is Callable:
			holder.set(name, Callable())
		elif held is Array or held is Dictionary:
			var none: Variant = held.duplicate() # Of the same type.
			none.clear()
			holder.set(name, none)
