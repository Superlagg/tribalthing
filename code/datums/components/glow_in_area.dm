/datum/component/glow_in_area
	/// rads per 2 seconds
	var/list/glow_areas = list()
	var/glowing = FALSE
	dupe_mode = COMPONENT_DUPE_UNIQUE_PASSARGS

// pass it a list of area_type = "#color"
/datum/component/glow_in_area/Initialize(list/areas)
	if(!isatom(parent))
		return COMPONENT_INCOMPATIBLE
	if(!areas)
		return COMPONENT_INCOMPATIBLE // gotta have some areas to glow in
	for(var/aref in areas)
		if(!ispath(aref, /area))
			continue
		glow_areas[aref] = areas[aref]
	if(!glow_areas)
		return COMPONENT_INCOMPATIBLE
	START_PROCESSING(SSprocessing, src)

/datum/component/glow_in_area/Process()
	var/atom/me = parent
	var/area/my_area = get_area(me)
	if(!glow_areas[my_area.type])
		unglow()
		return
	var/glow_color = glow_areas[my_area.type]
	glow(glow_color)

/datum/component/glow_in_area/proc/glow()
	if(glowing)
		return
	glowing = TRUE
	var/atom/me = parent
	me.add_filter("glowy", 1, list("type"="outline", "size"=1, "color"= "#00ff00"))

/datum/component/glow_in_area/proc/unglow()
	if(!glowing)
		return
	glowing = FALSE
	var/atom/me = parent
	me.remove_filter("glowy")

/// tells the radiation subsys (that really does all the work) to remove this tile from its radlist
/datum/component/glow_in_area/UnregisterFromParent()
	unglow()
	STOP_PROCESSING(SSprocessing, src)
