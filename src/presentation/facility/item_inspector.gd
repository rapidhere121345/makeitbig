extends HBoxContainer
## The item mounted here is the same physical piece the player pointed at.
## Base and affix effects never include bonuses from the rest of the build.
const Seals := preload("res://src/presentation/art/pair_seals.gd")
const Ui := preload("res://src/presentation/ui_kit.gd")
const Ink := preload("res://src/presentation/facility_widgets.gd")
const Exchange := preload("res://src/presentation/facility/chance_exchange.gd")
const Effects := preload("res://src/presentation/facility/inscriptions.gd")
const Plinth := preload("res://src/presentation/item_plinth.gd")
const ProjectionView := preload("res://src/presentation/facility/arrow_projection.gd")
const Tokens := preload("res://src/presentation/art/law_tokens.gd")
const Modal := preload("res://src/presentation/modal_frame.gd")
const Shell := preload("res://src/presentation/shell_theme.gd")
const ItemWords := preload("res://src/presentation/facility/item_text.gd")
const Readable := preload("res://src/presentation/player_readable_build.gd")


func _init() -> void:
	name = "ItemInspector"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_theme_constant_override("separation",28)


func present(snapshot: Dictionary, item: Dictionary, title: String, traits: Dictionary,
		readable: Readable, salvage := {}) -> void:
	for child in get_children():
		child.free()
	var dialog := get_parent() as AcceptDialog
	var preview: Dictionary = snapshot.get("equip_previews",{}).get(item.instance_id,{})
	var draft := snapshot.has("forecast_view")
	var worn: bool = not draft and snapshot.get("active_build",{}).get("equipped_item_ids",{}).get(item.slot)==item.instance_id
	var mount := VBoxContainer.new()
	mount.custom_minimum_size.x = 184
	mount.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(mount)
	var plinth := Plinth.new()
	mount.add_child(plinth)
	plinth.present(item,traits)
	var state := Ink.body_label("Forecast" if draft else "Worn" if worn else "In Bag", ProjectionView.Jade if worn else Shell.NEUTRAL)
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mount.add_child(state)
	var divider := ColorRect.new()
	divider.color = Color("42546b")
	divider.custom_minimum_size.x = 1
	add_child(divider)
	var scroll := ScrollContainer.new()
	scroll.name = "EquipmentReadings"
	scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = FOCUS_ALL
	add_child(scroll)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_EXPAND_FILL
	page.size_flags_vertical = SIZE_EXPAND_FILL
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override("separation",12)
	scroll.add_child(page)
	var caption := Ink.heading_label(title)
	caption.name = "ItemCaption"
	caption.add_theme_font_size_override("font_size",28)
	page.add_child(caption)
	var stats := Effects.new()
	page.add_child(stats)
	stats.present(item, readable, traits)
	var rune := String(item.get("rune_id",""))
	var law := String(item.get("law_id",""))
	if not rune.is_empty():
		_effect(page,rune,"Rune",readable.rune_title(rune),ProjectionView.Jade)
	if not law.is_empty():
		_effect(page,law,"Law",readable.law_title(law),ProjectionView.Gold)
	if salvage.is_empty():
		var build: Dictionary = snapshot.get("resolved_build",{}) if worn else preview.get("resolved_build",{})
		if draft:
			build = snapshot.forecast_view.get("build_comparison",{}).get("result_build",{})
		var chance := Exchange.rows(snapshot,item,preview,readable) if not worn else {}
		if not chance.is_empty():
			var exchange := Exchange.new()
			page.add_child(exchange)
			exchange.present(chance)
		var forecast := ProjectionView.new()
		page.add_child(forecast)
		forecast.present(build,worn,false,draft and bool(snapshot.forecast_view.get("target_is_equipped",false)))
		var focus_roll := String(snapshot.get("forecast_view",{}).get("family_id",""))
		var reading := stats.reading(focus_roll,chance.is_empty())
		if not draft and preview.has("transfer"):
			page.add_child(Ink.note_label("Equip alone leaves the effect on your old gear. Choose Move & equip to take it with you."))
		elif not draft and (rune=="breeding_split" or law=="pack_hunt_mark"):
			page.add_child(Ink.note_label("Both arrows share the same expiry. A split never resets the clock."))
		elif not reading.is_empty():
			var note := Ink.note_label(reading)
			note.name = "AffixReading"
			page.add_child(note)
	else:
		_salvage_terms(page,salvage,worn)
	var available := dialog.get_parent().get_viewport().get_visible_rect().size
	show()
	Modal.present(dialog,Vector2i(minf(944,available.x-44),minf(566,available.y-78)))


func _effect(page: Container, id: String, kind: String, title: String, color: Color) -> void:
	var tag := Ink.body_label(tr(kind) + "   ·   " + tr(title),color)
	tag.name = "Mounted" + kind
	page.add_child(Seals.with_icon(id,tag))


func _salvage_terms(page: Container, surrender: Dictionary, worn: bool) -> void:
	var row := HBoxContainer.new()
	row.name = "SalvageReturn"
	row.add_theme_constant_override("separation",12)
	page.add_child(row)
	var key := String(surrender.operation)
	if Tokens.icon(key):
		var icon := Ui.icon_node(Tokens.icon(key),Vector2.ONE*48,false,TextureRect.STRETCH_SCALE)
		row.add_child(icon)
	var label := Ink.body_label(tr(ItemWords.LAW_TALLY_LABELS[key])+"  × "+str(surrender.amount),ProjectionView.Gold)
	label.size_flags_vertical = SIZE_SHRINK_CENTER
	row.add_child(label)
	var note := "Salvage permanently destroys this item."
	if worn:
		note = "This will unequip and permanently destroy the item you are wearing."
	page.add_child(Ink.body_label(note,ProjectionView.Warning))
	if surrender.get("protected",false):
		var lost := Ink.body_label("This effect is a one-time reward. It won’t drop again.",ProjectionView.Gold)
		lost.name = "UniqueEffectWarning"
		page.add_child(lost)
		page.add_child(Ink.note_label("To keep the effect, wear this item and move it to another drop."))
