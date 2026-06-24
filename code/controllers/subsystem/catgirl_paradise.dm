SUBSYSTEM_DEF(catgirl_paradise)
	name = "CGP"
	flags = SS_BACKGROUND|SS_NO_INIT
	wait = 3 SECONDS
	// holds CGP related data
	// updates for all things that has ever had a player in them
	// format: list("atom_of_mob_<uid>" = /datum/cgp_data)
	var/list/cgp_data = list()
	var/list/objective_data = list() // for things that arent players but still need to be tracked, like lulubelle and the ambergris

/datum/controller/subsystem/catgirl_paradise/fire(resumed)
	for(var/datum/cgp_data/data in cgp_data)
		if(!data)
			stack_trace("No CGP data for [hasplayed] ([hasplayed.get_uid()]) error code: FLIPPY-LONG-TAIL-BRUSHIES")
			continue
		if(!data.mob_online())
			continue
		update_catgirl_paradise_hud(data)
		// tick_catgirl_paradise(C.mob) // uncomment when we have a use

/datum/controller/subsystem/catgirl_paradise/proc/get_cgp_data(mob/plyr)
	if(!plyr)
		return null
	var/key = plyr.get_uid()
	var/datum/cgp_data/data = cgp_data[key]
	if(!data)
		data = new /datum/cgp_data(plyr)
		cgp_data[key] = data
	return cgp_data[key]

/datum/controller/subsystem/catgirl_paradise/proc/on_mob_spawned(mob/plyr)
	if(!plyr)
		return
	var/datum/cgp_data/data = get_cgp_data(plyr)
	if(!data)
		stack_trace("No CGP data for [plyr] ([plyr.get_uid()]) error code: FLIPPY-LONG-TAIL-BRUSHIES")
		return
	auto_assign_catgirlification(data)
	update_catgirl_paradise_hud(data)

/// on spawn in, assign their team, and make it their original one!
/datum/controller/subsystem/catgirl_paradise/proc/on_role_assigned(mob/plyr, datum/job/job)
	if(!plyr)
		CRASH("No mob provided to on_role_assigned in catgirl_paradise subsystem, error code: LOUD-YIFFY-PAWBS")
	if(!plyr.mind)
		CRASH("No mind provided to on_role_assigned in catgirl_paradise subsystem, error code: HISSING-YIFFY-PAWBS")
	if(!job)
		CRASH("No job provided to on_role_assigned in catgirl_paradise subsystem, error code: QUIET-YIFFY-PAWBS")
	var/datum/cgp_data/data = get_cgp_data(plyr)
	if(!data)
		CRASH("No CGP data for [plyr] ([plyr.get_uid()]) error code: FLIPPY-LONG-TAIL-BRUSHIES")
	var/mind_team = CGP_FACTION_NEITHER // not unassigned, cus we're assigning it now
	var/datum/job/cgp/team_job
	if(istype(job, /datum/job/cgp))
		team_job = job
		mind_team = team_job.cgp_team
	data.set_original_team(mind_team)
	update_catgirl_paradise_hud(data)

/datum/controller/subsystem/catgirl_paradise/proc/auto_assign_catgirlification(datum/cgp_data/data)
	if(!data)
		return
	if(data.already_assigned())
		return
	var/mob/plyr = data.get_mob()
	if(!istype(plyr, /mob/living))
		return
	var/job/cgp/team_job = SSjob.GetJob(plyr.mind)
	if(istype(team_job, /datum/job/cgp))
		data.set_original_team(team_job.cgp_team)
		return

	var/desired_team = CGP_FACTION_NEITHER

	var/iscat = (CGP_FACTION_CATGIRL in plyr.faction)
	var/ismur = (CGP_FACTION_MURRINE in plyr.faction)

	if(iscat && ismur)
		data.set_team(CGP_FACTION_BOTH) // both
	else if(iscat)
		data.set_team(CGP_FACTION_CATGIRL) // catgirl
	else if(ismur)
		data.set_team(CGP_FACTION_MURRINE) // murrine
	else
		data.set_team(CGP_FACTION_NEITHER) // neither

/datum/controller/subsystem/catgirl_paradise/proc/update_catgirl_paradise_hud(datum/cgp_data/data)
	if(!data)
		return
	if(!data.client)
		return
	var/image/cgpi = data.get_indicator_image()
	SSpornhud.catalogue_part(src, PHUD_CATGIRL_INDICATOR, cgpi) // yeah i know

/datum/controller/subsystem/catgirl_paradise/proc/tick_catgirl_paradise(datum/cgp_data/data)

/datum/controller/subsystem/catgirl_paradise/proc/get_team(mob/plyr)
	if(!plyr)
		return CGP_FACTION_NEITHER
	var/datum/cgp_data/data = get_cgp_data(plyr)
	if(!data)
		stack_trace("No CGP data for [plyr] ([plyr.get_uid()]) error code: FLIPPY-LONG-TAIL-BRUSHIES")
		return CGP_FACTION_NEITHER
	return data.get_team()

/datum/controller/subsystem/catgirl_paradise/proc/is_same_team(mob/plyr1, mob/plyr2)
	if(!plyr1 || !plyr2)
		return FALSE
	var/team1 = get_team(plyr1)
	var/team2 = get_team(plyr2)
	if(team1 == CGP_FACTION_NEITHER || team2 == CGP_FACTION_NEITHER)
		return FALSE
	if(team1 == CGP_FACTION_BOTH || team2 == CGP_FACTION_BOTH)
		return TRUE
	return team1 == team2

/datum/controller/subsystem/catgirl_paradise/proc/open_cgp_menu(datum/cgp_data/data)
	if(!data)
		return
	data.menu()

/datum/cgp_data
	var/datum/weakref/parent_ref
	var/team = CGP_FACTION_NEITHER_UNASSIGNED
	var/original_team = CGP_FACTION_NEITHER_UNASSIGNED
	var/user_phud_update_needed = FALSE
	var/update_indicator_image = FALSE
	var/icon/indicator_icon = 'icons/mob/hud.dmi'
	var/indicator_mode = CGP_INDICATOR_EVERYONE
	var/indicator_use_blacklist = FALSE
	var/list/indicator_blacklist = list()
	var/image/cached_indicator_image

/datum/cgp_data/New(mob/plyr)
	parent_ref = GET_WEAKREF(plyr)

/datum/cgp_data/Destroy(force, ...)
	parent_ref = null
	for(var/uid in indicator_blacklist)
		indicator_blacklist[uid] = null
	indicator_blacklist = list()
	cached_indicator_image = null
	. = ..()

/datum/cgp_data/proc/get_mob()
	return GET_WEAKREF(parent_ref)

/datum/cgp_data/proc/set_team(new_team)
	team = new_team
	update_indicator_image = TRUE
	user_phud_update_needed = TRUE

/datum/cgp_data/proc/set_original_team(new_team)
	original_team = new_team
	set_team(new_team)

/datum/cgp_data/proc/get_indicator_image()
	if(!update_indicator_image && cached_indicator_image)
		return cached_indicator_image
	var/icon_state = "neither"
	switch(team)
		if(CGP_FACTION_CATGIRL)
			icon_state = "catgirl"
		if(CGP_FACTION_MURRINE)
			icon_state = "murrine"
		if(CGP_FACTION_BOTH)
			icon_state = "both"
	cached_indicator_image = image(indicator_icon, src, icon_state)
	update_indicator_image = FALSE
	return cached_indicator_image

/datum/cgp_data/proc/get_team()
	return team

/datum/cgp_data/proc/get_original_team()
	return original_team

/datum/cgp_data/proc/mob_online()
	var/mob/plyr = get_mob()
	if(!plyr)
		return FALSE
	if(!plyr.client)
		return FALSE
	return TRUE

/datum/cgp_data/proc/adjust_indicator_mode(new_mode)
	indicator_mode = new_mode
	user_phud_update_needed = TRUE

/datum/cgp_data/proc/adjust_indicator_blacklist(mob/living/target, is_add)
	var/target_key = target.get_uid()
	if(is_add)
		indicator_blacklist[target_key] = WEAKREF(target)
	else
		indicator_blacklist -= target_key
	user_phud_update_needed = TRUE

/datum/cgp_data/proc/is_target_blacklisted(mob/living/target)
	var/target_key = target.get_uid()
	return indicator_blacklist[target_key]

/datum/cgp_data/proc/already_assigned()
	return original_team != CGP_FACTION_NEITHER_UNASSIGNED

/datum/cgp_data/proc/menu()
	var/mob/plyr = get_mob()
	if(!plyr)
		return
	if(!plyr.client)
		return

	var/list/dat = list("<center>")
	dat += "<div width=100% height=100% border=1>"
	dat += "<center><h1>CATGIRL PARADISE</h1></center>"
	dat += "<ul>"
	switch(team)
		if(CGP_FACTION_CATGIRL)
			dat += "<li>You are a part of the Nyan-Nyan Neko Nyampire!</li>"
			dat += "<ul>"
			dat += "<li>Go around and beat up those Colonial Murrines!</li>"
			dat += "<li>Capture them and take them home!</li>"
			dat += "<li>Protect the Feline Ambergris (ew) and Lulubelle the Cow!</li>"
			dat += "<li>Capture the Murrines' Devil Dog and Secret Documents!</li>"
			dat += "</ul>"
		if(CGP_FACTION_MURRINE)
			dat += "<li>Team Murrine</li>"
		if(CGP_FACTION_BOTH)
			dat += "<li>Team Both</li>"
		if(CGP_FACTION_NEITHER)
			dat += "<li>Team Neither</li>"
	dat += "</ul>"

	winshow(src, "cgp_menu_pro", TRUE)
	var/datum/browser/popup = new(src, "cgp_menu_pro", "<div align='center'>=^w^=</div>", 400, 500)
	popup.set_content(dat.Join())
	popup.open(FALSE)
	onclose(src, "cgp_menu_pro", src)





/datum/cgp_objective
	var/datum/weakref/atom_ref
	/// shows up on the hud for certain teams
	var/title_catgirl
	var/title_murrine
	var/title_else
	/// if theres multiple of the same objective, this gets added to the end of the title. Autogenerated!
	var/multiple_suffix
	var/desc_catgirl
	var/desc_murrine
	var/desc_else
	/// used by the objective atom to determine what objective it is. like, is it lulubelle, the ambergris, etc
	var/objective_tag
	// so in case it somehow vanishes, it'll respawn wherever it was
	var/orig_x
	var/orig_y
	var/orig_z
	var/area/orig_area
	/// When a "score" is counted, which faction gets it? either catgirl, murrine, both, or neither
	var/score_faction = CGP_FACTION_NEITHER
	var/area/score_area
	var/score_if_inside_area
	var/score_if_outside_area
	var/score_if_this_far_from_spawn
	var/score_if_carried_by_faction
	/// stuff for end of round objective popups
	/// supports tags: %n for name
	var/round_end_desc_catgirl
	var/round_end_desc_murrine
	var/round_end_desc_else
	/// who won? set by end of round
	var/winning_faction
	/// in case someone didnt set up the objective properly
	var/uncompletable = FALSE

/datum/cgp_objective/New(atom/jective)
	if(!istype(jective, /atom))
		CRASH("Invalid objective atom provided to cgp_objective, error code: FLUFFY-EXPIE-PAWBS")
	atom_ref = GET_WEAKREF(jective)
	orig_x = jective.x
	orig_y = jective.y
	orig_z = jective.z
	var/area/A = get_area(jective)
	orig_area = A.type
	if(!LAZYLEN(title_catgirl))
		title_catgirl = title_else
	if(!LAZYLEN(title_murrine))
		title_murrine = title_else
	if(!LAZYLEN(desc_catgirl))
		desc_catgirl = desc_else
	if(!LAZYLEN(desc_murrine))
		desc_murrine = desc_else
	if(!LAZYLEN(round_end_desc_catgirl))
		round_end_desc_catgirl = round_end_desc_else
	if(!LAZYLEN(round_end_desc_murrine))
		round_end_desc_murrine = round_end_desc_else

/datum/cgp_objective/Destroy()
	atom_ref = null
	. = ..()

/datum/cgp_objective/proc/get_atom()
	return GET_WEAKREF(atom_ref)

/datum/cgp_objective/proc/get_text(mob/plyr, kind = CGP_TEXT_TITLE)
	var/rawtxt
	switch(SScatgirl_paradise.get_team(plyr))
		if(CGP_FACTION_CATGIRL)
			switch(kind)
				if(CGP_TEXT_TITLE)
					rawtxt = title_catgirl
				if(CGP_TEXT_DESC)
					rawtxt = desc_catgirl
		if(CGP_FACTION_MURRINE)
			switch(kind)
				if(CGP_TEXT_TITLE)
					rawtxt = title_murrine
				if(CGP_TEXT_DESC)
					rawtxt = desc_murrine
		else
			switch(kind)
				if(CGP_TEXT_TITLE)
					rawtxt = title_else
				if(CGP_TEXT_DESC)
					rawtxt = desc_else
	var/atom/jective = get_atom()
	rawtxt = replace(rawtxt, "%n", jective.name)
	if(multiple_suffix)
		rawtxt = "[rawtxt] [multiple_suffix]"
	return rawtxt

/datum/cgp_objective/proc/get_round_end_text()
	if(!winning_faction)
		return "Nobody won this thing! Cool! Thats just great!"
	switch(winning_faction)
		if(CGP_FACTION_CATGIRL)
			return round_end_desc_catgirl
		if(CGP_FACTION_MURRINE)
			return round_end_desc_murrine
		else
			return round_end_desc_else

/datum/cgp_objective/proc/check_objective_completion()
	var/atom/jective = get_atom()
	if(!jective)
		return FALSE
	if(score_faction == CGP_FACTION_NEITHER)
		return FALSE
	if(!score_area && !score_if_this_far_from_spawn && !score_if_carried_by_faction)
		return FALSE
	if(score_area && !score_if_inside_area && !score_if_outside_area)
		return FALSE
	var/area/A = get_area(jective)
	var/turf/T = get_turf(jective)
	var/turf/T_orig = locate(orig_x, orig_y, orig_z)
	var/area/A_orig = get_area(T_orig)
	if(score_area)
		if(score_if_inside_area && A != score_area)
			return FALSE
		if(score_if_outside_area && A == score_area)
			return FALSE







