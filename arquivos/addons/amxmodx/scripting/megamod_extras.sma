/* MegaMod Extras - poderes e habilidades classicas de servidores CS 1.6,
   todas com liga/desliga no menu. Abrir: /extras no chat (ou pelo /menu). */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>

native mm_get_level(id) // megamod.sma

enum _:XFeat {
	X_HOOK, X_JETPACK, X_PARACHUTE, X_BHOP, X_MULTIJUMP,
	X_MINES, X_MEDKIT, X_REGEN, X_SPAWNPROT, X_KNIFEDUEL, X_LASTMAN, X_REVIVE,
	X_ROUNDSOUND, X_DMGFLOAT, X_HITMARK, X_NADETRAIL, X_WPNGLOW, X_TIMER,
	X_HEROES
}
new const XName[XFeat][] = {
	"Gancho / corda (tecla F)", "Jetpack (tecla V)", "Paraquedas (segure E caindo)", "Bunny hop automatico (segure pulo)", "Pulo duplo",
	"Laser mines (tecla N, 2 por rodada)", "Kit medico cai de quem morre", "Regenerar vida fora de combate", "Protecao ao nascer (3 s)",
	"Duelo de faca no 1 contra 1", "Bonus de ultimo sobrevivente", "Reviver aliado (segure E no corpo)",
	"Musica de fim de rodada (arquivos)", "Numeros de dano saltando", "Hit marker (X ao acertar)", "Rastro de granadas", "Armas no chao brilham",
	"Cronometro kz/surf (com recorde)",
	"Poderes de heroi (/heroi)"
}
new const bool:XDefault[XFeat] = {
	true, true, true, false, false,
	true, true, true, true, true, true, true,
	true, false, true, true, true, true,
	true
}
new const XC_MOVE[]  = { X_HOOK, X_JETPACK, X_PARACHUTE, X_BHOP, X_MULTIJUMP }
new const XC_FIGHT[] = { X_MINES, X_MEDKIT, X_REGEN, X_SPAWNPROT, X_KNIFEDUEL, X_LASTMAN, X_REVIVE }
new const XC_FX[]    = { X_ROUNDSOUND, X_DMGFLOAT, X_HITMARK, X_NADETRAIL, X_WPNGLOW, X_TIMER }
enum { XC_M, XC_F, XC_E }

new bool:x_on[XFeat], x_cfg[128], x_cat[33], x_weather

/* herois */
enum { H_NONE, H_SPEED, H_JUMP, H_GHOST, H_REGEN, H_TANK, H_VAMP, H_COUNT }
new const HeroName[H_COUNT][] = { "Nenhum", "Velocista (mais rapido)", "Saltador (gravidade baixa + pulo extra)", "Fantasma (quase invisivel)",
	"Regenerador (cura sozinho)", "Tanque (mais vida e colete)", "Vampiro (cura com o dano que causa)" }
new g_hero[33]

/* estado */
new bool:g_hooking[33], Float:g_hookPos[33][3]
new bool:g_jet[33], Float:g_fuel[33]
new g_jumps[33]
new Float:g_lastHurt[33]
new g_minesLeft[33]
new bool:g_protWasGod[33]
new bool:g_duelDone, bool:g_lastDone[3]
new Float:g_deadPos[33][3], bool:g_deadValid[33], Float:g_reviveTime[33], g_reviveTarget[33]
new Float:g_timerStart[33], bool:g_timerOn[33], Float:g_bestTime, g_recfile[128]
new g_hpPre[33]
new g_sprBeam, g_sprTrail

#define MAX_MINES 32
new g_mineOwner[MAX_MINES], Float:g_mineA[MAX_MINES][3], Float:g_mineB[MAX_MINES][3], CsTeams:g_mineTeam[MAX_MINES], bool:g_mineUsed[MAX_MINES]

new g_roundSnd[8][48], g_roundSndCount

public plugin_precache()
{
	g_sprBeam = precache_model("sprites/laserbeam.spr")
	g_sprTrail = precache_model("sprites/smoke.spr")
	precache_model("models/w_medkit.mdl")

	// musicas de fim de rodada opcionais: sound/megamod/fim1.wav ... fim8.wav
	new path[64]
	for (new i = 1; i <= 8; i++)
	{
		formatex(path, charsmax(path), "sound/megamod/fim%d.wav", i)
		if (file_exists(path)) { formatex(g_roundSnd[g_roundSndCount++], 47, "megamod/fim%d.wav", i); precache_sound(g_roundSnd[g_roundSndCount - 1]); }
	}

	// clima (chuva/neve precisa existir antes do mapa carregar)
	load_cfg()
	if (x_weather == 2) engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "env_rain"))
	if (x_weather == 3) engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "env_snow"))
}

public plugin_init()
{
	register_plugin("MegaMod Extras", "1.0", "local")

	register_clcmd("megamod_extras", "cmd_menu")
	register_clcmd("say /extras", "cmd_menu"); register_clcmd("mm_extras", "cmd_menu")
	register_clcmd("say /heroi", "cmd_hero"); register_clcmd("mm_heroi", "cmd_hero")
	register_clcmd("say /crosshair", "cmd_crosshair"); register_clcmd("mm_crosshair", "cmd_crosshair")
	register_clcmd("+hook", "hook_on");   register_clcmd("-hook", "hook_off")
	register_clcmd("+jetpack", "jet_on"); register_clcmd("-jetpack", "jet_off")
	register_clcmd("lasermine", "cmd_mine")

	RegisterHam(Ham_Spawn, "player", "fw_Spawn", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPre")
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPost", 1)
	RegisterHam(Ham_CS_Player_ResetMaxSpeed, "player", "fw_Speed", 1)
	RegisterHam(Ham_Use, "func_button", "fw_Button", 1)
	register_forward(FM_PlayerPreThink, "fw_PreThink")
	register_forward(FM_SetModel, "fw_SetModel")
	register_forward(FM_Touch, "fw_Touch")
	register_event("HLTV", "ev_newround", "a", "1=0", "2=0")
	register_logevent("ev_roundend", 2, "1=Round_End")

	register_srvcmd("mm_light", "srv_light")
	register_srvcmd("mm_save_all", "srv_save_all")
	register_srvcmd("mm_reload_all", "srv_reload_all")
	set_task(0.1, "tick", _, _, _, "b")
	set_task(1.0, "tick_slow", _, _, _, "b")
}

public plugin_cfg()
{
	get_configsdir(g_recfile, charsmax(g_recfile))
	add(g_recfile, charsmax(g_recfile), "/megamod_records.txt")
	g_bestTime = read_record()
	if (x_weather == 1) engfunc(EngFunc_LightStyle, 0, "c")
}

/* ---------------- configuracao salva ---------------- */

load_cfg()
{
	get_configsdir(x_cfg, charsmax(x_cfg))
	add(x_cfg, charsmax(x_cfg), "/megamod_extras_save.txt")
	for (new f = 0; f < XFeat; f++) x_on[f] = XDefault[f]
	new fp = fopen(x_cfg, "rt")
	if (!fp) return
	new line[96], sw[8], bits[64]
	fgets(fp, line, charsmax(line)); fclose(fp)
	parse(line, sw, charsmax(sw), bits, charsmax(bits))
	x_weather = clamp(str_to_num(sw), 0, 3)
	for (new f = 0; f < XFeat && bits[f]; f++) x_on[f] = (bits[f] == '1')
}

save_cfg()
{
	new bits[64]
	for (new f = 0; f < XFeat; f++) bits[f] = x_on[f] ? '1' : '0'
	bits[XFeat] = 0
	new fp = fopen(x_cfg, "wt")
	if (!fp) return
	fprintf(fp, "%d %s^n", x_weather, bits)
	fclose(fp)
}

/* volta a luz do mapa (Noite ou normal) depois de um efeito */
public srv_light() { engfunc(EngFunc_LightStyle, 0, x_weather == 1 ? "c" : "m"); return PLUGIN_HANDLED; }

public srv_save_all() { save_cfg(); return PLUGIN_CONTINUE; }
public srv_reload_all()
{
	load_cfg()
	engfunc(EngFunc_LightStyle, 0, x_weather == 1 ? "c" : "m")
	g_bestTime = read_record()
	return PLUGIN_CONTINUE
}

/* ---------------- menus ---------------- */

public cmd_menu(id)
{
	new menu = menu_create("\yMegaMod Extras", "menu_h")
	new item[96]
	formatex(item, charsmax(item), "Movimento \d(gancho, jetpack, paraquedas...) \y%d/%d", cnt(XC_MOVE, sizeof XC_MOVE), sizeof XC_MOVE)
	menu_additem(menu, item, "m")
	formatex(item, charsmax(item), "Combate \d(minas, kit medico, reviver...) \y%d/%d", cnt(XC_FIGHT, sizeof XC_FIGHT), sizeof XC_FIGHT)
	menu_additem(menu, item, "f")
	formatex(item, charsmax(item), "Efeitos \d(dano, hit marker, cronometro...) \y%d/%d", cnt(XC_FX, sizeof XC_FX), sizeof XC_FX)
	menu_additem(menu, item, "e")
	formatex(item, charsmax(item), "Poderes de heroi %s \d(seu: %s)", x_on[X_HEROES] ? "\y[ON]" : "\r[OFF]", HeroName[g_hero[id]])
	menu_additem(menu, item, "h")
	static const wname[][] = { "Normal", "Noite", "Chuva", "Neve" }
	formatex(item, charsmax(item), "Clima: \y%s \d(chuva/neve valem no proximo mapa)", wname[x_weather])
	menu_additem(menu, item, "w")
	menu_additem(menu, "Mudar a mira \d(cor e tamanho)", "c")
	menu_additem(menu, "\yConfigurar teclas automaticamente \d(F, V, N)", "k")
	menu_setprop(menu, MPROP_PERPAGE, 0)
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE) // sem paginacao o Sair so aparece forcado
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

cnt(const c[], n) { new k; for (new i = 0; i < n; i++) if (x_on[c[i]]) k++; return k; }

public menu_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	switch (info[0])
	{
		case 'm': cat_menu(id, XC_M)
		case 'f': cat_menu(id, XC_F)
		case 'e': cat_menu(id, XC_E)
		case 'h': { x_on[X_HEROES] = x_on[X_HEROES] ? false : true; save_cfg(); if (x_on[X_HEROES]) cmd_hero(id); else cmd_menu(id); }
		case 'w': {
			x_weather = (x_weather + 1) % 4
			engfunc(EngFunc_LightStyle, 0, x_weather == 1 ? "c" : "m")
			save_cfg()
			if (x_weather >= 2) client_print_color(id, print_team_default, "^4[Extras]^1 %s liga ao trocar de mapa (/menu > Mapas).", x_weather == 2 ? "A chuva" : "A neve")
			cmd_menu(id)
		}
		case 'c': { cmd_crosshair(id); cmd_menu(id); }
		case 'k': {
			client_cmd(id, "bind f +hook; bind v +jetpack; bind n lasermine; bind F4 megamod_extras")
			client_print_color(id, print_team_default, "^4[Extras]^1 Teclas: ^3F^1 gancho, ^3V^1 jetpack, ^3N^1 laser mine, ^3E^1 paraquedas/reviver, ^3F4^1 este menu.")
			cmd_menu(id)
		}
	}
	return PLUGIN_HANDLED
}

cat_size(c) { switch (c) { case XC_M: return sizeof XC_MOVE; case XC_F: return sizeof XC_FIGHT; } return sizeof XC_FX; }
cat_get(c, i) { switch (c) { case XC_M: return XC_MOVE[i]; case XC_F: return XC_FIGHT[i]; } return XC_FX[i]; }

cat_menu(id, c, page = 0)
{
	static const t[][] = { "\yMovimento", "\yCombate", "\yEfeitos" }
	new menu = menu_create(t[c], "cat_h")
	new item[96], info[4]
	for (new i = 0; i < cat_size(c); i++)
	{
		new f = cat_get(c, i)
		formatex(item, charsmax(item), "%s %s", XName[f], x_on[f] ? "\y[ON]" : "\r[OFF]")
		num_to_str(f, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_additem(menu, "\yLigar todos", "a1")
	menu_additem(menu, "\rDesligar todos", "a0")
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	x_cat[id] = c
	menu_display(id, menu, page)
}

public cat_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	new c = x_cat[id]
	if (info[0] == 'a') { for (new i = 0; i < cat_size(c); i++) x_on[cat_get(c, i)] = (info[1] == '1'); }
	else { new f = str_to_num(info); x_on[f] = x_on[f] ? false : true; }
	save_cfg()
	cat_menu(id, c, item / 7)
	return PLUGIN_HANDLED
}

/* ---------------- mira ---------------- */

public cmd_crosshair(id)
{
	static const colors[][] = { "50 250 50", "250 50 50", "50 250 250", "250 250 50", "250 250 250" }
	static const cnames[][] = { "verde", "vermelha", "ciano", "amarela", "branca" }
	static const sizes[][] = { "small", "medium", "large" }
	static step[33]
	new s = step[id]++ % (sizeof colors * sizeof sizes)
	new col = s % sizeof colors, sz = s / sizeof colors
	client_cmd(id, "cl_crosshair_color ^"%s^"; cl_crosshair_size %s", colors[col], sizes[sz])
	client_print_color(id, print_team_default, "^4[Extras]^1 Mira %s, tamanho %s (repita /crosshair para trocar)", cnames[col], sizes[sz])
	return PLUGIN_HANDLED
}

/* ---------------- herois ---------------- */

public cmd_hero(id)
{
	if (!x_on[X_HEROES]) { client_print_color(id, print_team_default, "^4[Extras]^1 Poderes desligados (/extras)."); return PLUGIN_HANDLED; }
	new title[96]
	formatex(title, charsmax(title), "\yEscolha seu heroi^n\dO poder cresce com seu nivel (nivel %d)", mm_level(id))
	new menu = menu_create(title, "hero_h")
	new info[4]
	for (new h = 1; h < H_COUNT; h++) { num_to_str(h, info, charsmax(info)); menu_additem(menu, HeroName[h], info); }
	menu_setprop(menu, MPROP_PERPAGE, 0)
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE) // sem paginacao o Sair so aparece forcado
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

public hero_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	g_hero[id] = str_to_num(info)
	client_print_color(id, print_team_default, "^4[Heroi]^1 Voce agora e ^3%s^1. Vale a partir do proximo renascer.", HeroName[g_hero[id]])
	return PLUGIN_HANDLED
}

mm_level(id) { return max(1, is_user_bot(id) ? get_cvar_num("mm_level") : mm_get_level(id)); }   // bots usam o nivel do dono do jogo

apply_hero(id)
{
	if (!x_on[X_HEROES] || !is_user_alive(id)) return
	new lv = mm_level(id)
	switch (g_hero[id])
	{
		case H_JUMP:  set_user_gravity(id, floatmax(0.4, 0.7 - 0.01 * float(lv)))
		case H_GHOST: set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, max(35, 120 - 3 * lv))
		case H_TANK:  { set_user_health(id, get_user_health(id) + 25 + 2 * lv); cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM); }
	}
	ExecuteHamB(Ham_CS_Player_ResetMaxSpeed, id)
}

public fw_Speed(id)
{
	if (is_user_alive(id) && x_on[X_HEROES] && g_hero[id] == H_SPEED)
	{
		new Float:s = get_user_maxspeed(id)
		if (s > 1.0) set_user_maxspeed(id, s * (1.10 + 0.005 * float(mm_level(id))))
	}
}

/* ---------------- spawn / morte / rodada ---------------- */

public fw_Spawn(id)
{
	if (!is_user_alive(id)) return
	g_hooking[id] = false; g_jet[id] = false; g_fuel[id] = 100.0
	g_minesLeft[id] = 2
	g_deadValid[id] = false
	g_timerOn[id] = false
	if (is_user_bot(id) && !g_hero[id]) g_hero[id] = 1 + random(H_COUNT - 1)
	set_task(0.6, "after_spawn", id)
	if (!is_user_bot(id)) { g_timerStart[id] = get_gametime(); }
}

public after_spawn(id)
{
	if (!is_user_alive(id)) return
	apply_hero(id)
	if (x_on[X_SPAWNPROT])
	{
		g_protWasGod[id] = bool:get_user_godmode(id)
		set_user_godmode(id, 1)
		if (!(x_on[X_HEROES] && g_hero[id] == H_GHOST))
			set_user_rendering(id, kRenderFxGlowShell, 255, 255, 255, kRenderNormal, 10)
		set_task(3.0, "prot_end", id + 7000)
	}
}

public prot_end(tid)
{
	new id = tid - 7000
	if (!is_user_alive(id)) return
	set_user_godmode(id, g_protWasGod[id] ? 1 : 0)
	if (!(x_on[X_HEROES] && g_hero[id] == H_GHOST)) set_user_rendering(id)
}

public fw_Killed(victim, attacker, gib)
{
	g_hooking[victim] = false; g_jet[victim] = false
	pev(victim, pev_origin, g_deadPos[victim])
	g_deadValid[victim] = true

	if (x_on[X_MEDKIT]) drop_medkit(g_deadPos[victim])
	set_task(0.2, "check_alive_counts")
}

public ev_newround()
{
	g_duelDone = false; g_lastDone[1] = g_lastDone[2] = false
	arrayset(g_mineUsed, false, MAX_MINES)
	arrayset(g_deadValid, false, 33)
	new ent = -1
	while ((ent = engfunc(EngFunc_FindEntityByString, ent, "classname", "mm_medkit"))) engfunc(EngFunc_RemoveEntity, ent)
}

public ev_roundend()
{
	if (x_on[X_ROUNDSOUND] && g_roundSndCount) client_cmd(0, "spk ^"%s^"", g_roundSnd[random(g_roundSndCount)])
}

public check_alive_counts()
{
	new t[32], ct[32], nt, nct
	get_players(t, nt, "ae", "TERRORIST")
	get_players(ct, nct, "ae", "CT")

	// ultimo sobrevivente (humano)
	if (x_on[X_LASTMAN])
	{
		if (nt == 1 && nct > 1 && !g_lastDone[1] && !is_user_bot(t[0])) { g_lastDone[1] = true; last_man(t[0], nct); }
		if (nct == 1 && nt > 1 && !g_lastDone[2] && !is_user_bot(ct[0])) { g_lastDone[2] = true; last_man(ct[0], nt); }
	}
	// duelo de faca (nao com respawn ligado: o 1x1 e so momentaneo e tiraria as armas)
	if (x_on[X_KNIFEDUEL] && !get_cvar_num("mm_respawn") && get_cvar_num("mm_mode") < 15 && !g_duelDone && nt == 1 && nct == 1 && (!is_user_bot(t[0]) || !is_user_bot(ct[0])))
	{
		g_duelDone = true
		for (new i = 0; i < 2; i++)
		{
			new p = i ? ct[0] : t[0]
			strip_user_weapons(p); give_item(p, "weapon_knife"); set_user_health(p, 100)
		}
		set_dhudmessage(255, 255, 0, -1.0, 0.25, 0, 0.0, 4.0)
		show_dhudmessage(0, "DUELO DE FACA!^n1 contra 1, so na faca")
	}
}

last_man(id, enemies)
{
	set_user_health(id, get_user_health(id) + 25 * enemies)
	cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
	set_dhudmessage(0, 255, 255, -1.0, 0.3, 0, 0.0, 3.0)
	if (file_exists("sound/megamod/lastman.wav")) client_cmd(id, "spk ^"megamod/lastman^"")
	show_dhudmessage(id, "ULTIMO SOBREVIVENTE!^n+%d de vida, colete novo", 25 * enemies)
}

/* ---------------- kit medico ---------------- */

drop_medkit(const Float:o[3])
{
	new ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "info_target"))
	if (!pev_valid(ent)) return
	set_pev(ent, pev_classname, "mm_medkit")
	engfunc(EngFunc_SetModel, ent, "models/w_medkit.mdl")
	new Float:mins[3] = {-8.0, -8.0, 0.0}, Float:maxs[3] = {8.0, 8.0, 12.0}
	engfunc(EngFunc_SetSize, ent, mins, maxs)
	set_pev(ent, pev_solid, SOLID_TRIGGER)
	set_pev(ent, pev_movetype, MOVETYPE_TOSS)
	engfunc(EngFunc_SetOrigin, ent, o)
	set_pev(ent, pev_renderfx, kRenderFxGlowShell)
	new Float:col[3] = {0.0, 255.0, 0.0}
	set_pev(ent, pev_rendercolor, col)
	set_pev(ent, pev_renderamt, 10.0)
}

public fw_Touch(ent, toucher)
{
	if (!pev_valid(ent) || toucher < 1 || toucher > 32 || !is_user_alive(toucher)) return FMRES_IGNORED
	static cls[16]
	pev(ent, pev_classname, cls, charsmax(cls))
	if (!equal(cls, "mm_medkit")) return FMRES_IGNORED
	new hp = get_user_health(toucher)
	if (hp >= 100) return FMRES_IGNORED
	set_user_health(toucher, min(hp + 25, 100))
	client_cmd(toucher, "spk items/smallmedkit1")
	engfunc(EngFunc_RemoveEntity, ent)
	return FMRES_IGNORED
}

/* ---------------- dano ---------------- */

public fw_DmgPre(victim, inflictor, attacker, Float:dmg, bits)
{
	g_hpPre[victim] = get_user_health(victim)
	g_lastHurt[victim] = get_gametime()
}

public fw_DmgPost(victim, inflictor, attacker, Float:dmg, bits)
{
	if (attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker)) return
	new d = g_hpPre[victim] - (is_user_alive(victim) ? get_user_health(victim) : 0)
	if (d <= 0) return

	if (x_on[X_HEROES] && g_hero[attacker] == H_VAMP && is_user_alive(attacker))
		set_user_health(attacker, min(get_user_health(attacker) + max(1, d * (15 + mm_level(attacker) / 2) / 100), 150))

	if (is_user_bot(attacker)) return
	new bool:hs = get_pdata_int(victim, 75, 5) == 1
	if (x_on[X_HITMARK])
	{
		set_hudmessage(255, 255, 255, -1.0, -1.0, 0, 0.0, 0.15, 0.0, 0.05, 3)
		show_hudmessage(attacker, "\   /^n   ^n/   \")
		client_cmd(attacker, "spk buttons/lightswitch2")
	}
	if (x_on[X_DMGFLOAT])
	{
		if (hs) set_dhudmessage(255, 60, 60, random_float(0.42, 0.56), random_float(0.38, 0.46), 0, 0.0, 0.6, 0.0, 0.3)
		else    set_dhudmessage(255, 220, 80, random_float(0.42, 0.56), random_float(0.38, 0.46), 0, 0.0, 0.6, 0.0, 0.3)
		show_dhudmessage(attacker, "%d%s", d, hs ? "!" : "")
	}
}

/* ---------------- gancho / jetpack ---------------- */

public hook_on(id)
{
	if (!x_on[X_HOOK] || !is_user_alive(id)) return PLUGIN_HANDLED
	new o[3]; get_user_origin(id, o, 3)
	IVecFVec(o, g_hookPos[id])
	g_hooking[id] = true
	client_cmd(id, "spk weapons/xbow_hit2")
	return PLUGIN_HANDLED
}
public hook_off(id) { g_hooking[id] = false; return PLUGIN_HANDLED; }
public jet_on(id)  { if (x_on[X_JETPACK] && is_user_alive(id)) g_jet[id] = true; return PLUGIN_HANDLED; }
public jet_off(id) { g_jet[id] = false; return PLUGIN_HANDLED; }

/* ---------------- laser mines ---------------- */

public cmd_mine(id)
{
	if (!x_on[X_MINES] || !is_user_alive(id)) return PLUGIN_HANDLED
	if (g_minesLeft[id] <= 0) { client_print(id, print_center, "Sem minas nesta rodada"); return PLUGIN_HANDLED; }

	new Float:eye[3], Float:ang[3], Float:fwd[3], Float:end[3], Float:ofs[3]
	pev(id, pev_origin, eye); pev(id, pev_view_ofs, ofs)
	eye[0] += ofs[0]; eye[1] += ofs[1]; eye[2] += ofs[2]
	pev(id, pev_v_angle, ang)
	engfunc(EngFunc_MakeVectors, ang)
	global_get(glb_v_forward, fwd)
	for (new i = 0; i < 3; i++) end[i] = eye[i] + fwd[i] * 128.0
	new tr = create_tr2()
	engfunc(EngFunc_TraceLine, eye, end, IGNORE_MONSTERS, id, tr)
	new Float:frac; get_tr2(tr, TR_flFraction, frac)
	if (frac >= 1.0) { free_tr2(tr); client_print(id, print_center, "Mire numa parede perto"); return PLUGIN_HANDLED; }
	new Float:wall[3], Float:nrm[3]
	get_tr2(tr, TR_vecEndPos, wall); get_tr2(tr, TR_vecPlaneNormal, nrm)
	free_tr2(tr)

	// o laser sai da parede na direcao da normal ate bater em outra coisa
	new Float:a[3], Float:far[3]
	for (new i = 0; i < 3; i++) { a[i] = wall[i] + nrm[i] * 2.0; far[i] = a[i] + nrm[i] * 2048.0; }
	tr = create_tr2()
	engfunc(EngFunc_TraceLine, a, far, IGNORE_MONSTERS, 0, tr)
	new Float:b[3]; get_tr2(tr, TR_vecEndPos, b)
	free_tr2(tr)

	for (new m = 0; m < MAX_MINES; m++)
	{
		if (g_mineUsed[m]) continue
		g_mineUsed[m] = true; g_mineOwner[m] = id; g_mineTeam[m] = cs_get_user_team(id)
		g_mineA[m] = a; g_mineB[m] = b
		g_minesLeft[id]--
		client_print(id, print_center, "Laser mine plantada (%d restante)", g_minesLeft[id])
		client_cmd(id, "spk weapons/mine_deploy")
		break
	}
	return PLUGIN_HANDLED
}

check_mines()
{
	for (new m = 0; m < MAX_MINES; m++)
	{
		if (!g_mineUsed[m]) continue
		new owner = g_mineOwner[m]
		if (!is_user_connected(owner)) { g_mineUsed[m] = false; continue; }

		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_BEAMPOINTS)
		engfunc(EngFunc_WriteCoord, g_mineA[m][0]); engfunc(EngFunc_WriteCoord, g_mineA[m][1]); engfunc(EngFunc_WriteCoord, g_mineA[m][2])
		engfunc(EngFunc_WriteCoord, g_mineB[m][0]); engfunc(EngFunc_WriteCoord, g_mineB[m][1]); engfunc(EngFunc_WriteCoord, g_mineB[m][2])
		write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(2); write_byte(5); write_byte(0)
		if (g_mineTeam[m] == CS_TEAM_T) { write_byte(255); write_byte(30); write_byte(30); }
		else { write_byte(30); write_byte(120); write_byte(255); }
		write_byte(150); write_byte(0)
		message_end()

		new tr = create_tr2()
		engfunc(EngFunc_TraceLine, g_mineA[m], g_mineB[m], DONT_IGNORE_MONSTERS, 0, tr)
		new hit = get_tr2(tr, TR_pHit)
		free_tr2(tr)
		if (hit >= 1 && hit <= 32 && is_user_alive(hit) && cs_get_user_team(hit) != g_mineTeam[m])
		{
			g_mineUsed[m] = false
			message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
			write_byte(TE_TAREXPLOSION)
			engfunc(EngFunc_WriteCoord, g_mineA[m][0]); engfunc(EngFunc_WriteCoord, g_mineA[m][1]); engfunc(EngFunc_WriteCoord, g_mineA[m][2])
			message_end()
			ExecuteHamB(Ham_TakeDamage, hit, owner, owner, 300.0, DMG_BLAST)
		}
	}
}

/* ---------------- loops ---------------- */

public tick()
{
	check_mines()
	new players[32], n
	get_players(players, n, "a")
	for (new i = 0; i < n; i++)
	{
		new id = players[i]
		if (g_hooking[id] && x_on[X_HOOK])
		{
			new Float:o[3], Float:v[3]
			pev(id, pev_origin, o)
			for (new k = 0; k < 3; k++) v[k] = g_hookPos[id][k] - o[k]
			new Float:len = vector_length(v)
			if (len > 40.0)
			{
				for (new k = 0; k < 3; k++) v[k] = v[k] / len * 650.0
				set_pev(id, pev_velocity, v)
			}
			message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
			write_byte(TE_BEAMENTPOINT)
			write_short(id)
			engfunc(EngFunc_WriteCoord, g_hookPos[id][0]); engfunc(EngFunc_WriteCoord, g_hookPos[id][1]); engfunc(EngFunc_WriteCoord, g_hookPos[id][2])
			write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(2); write_byte(6); write_byte(0)
			write_byte(200); write_byte(200); write_byte(200); write_byte(180); write_byte(0)
			message_end()
		}
		if (g_jet[id] && x_on[X_JETPACK])
		{
			if (g_fuel[id] > 0.0)
			{
				new Float:v[3], Float:ang[3], Float:fwd[3]
				pev(id, pev_velocity, v); pev(id, pev_v_angle, ang)
				ang[0] = 0.0
				engfunc(EngFunc_MakeVectors, ang); global_get(glb_v_forward, fwd)
				v[0] += fwd[0] * 40.0; v[1] += fwd[1] * 40.0
				v[2] = floatmin(v[2] + 90.0, 300.0)
				set_pev(id, pev_velocity, v)
				g_fuel[id] -= 2.5
				new o[3]; get_user_origin(id, o)
				message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
				write_byte(TE_SPRITE)
				write_coord(o[0]); write_coord(o[1]); write_coord(o[2] - 30)
				write_short(g_sprTrail); write_byte(4); write_byte(120)
				message_end()
				client_print(id, print_center, "Combustivel: %d%%", floatround(g_fuel[id]))
			}
			else client_print(id, print_center, "Sem combustivel - pise no chao para recarregar")
		}
		if (pev(id, pev_flags) & FL_ONGROUND) g_fuel[id] = floatmin(g_fuel[id] + 1.5, 100.0)
	}
}

public tick_slow()
{
	new players[32], n
	get_players(players, n, "a")
	new Float:now = get_gametime()
	for (new i = 0; i < n; i++)
	{
		new id = players[i], hp = get_user_health(id)
		new bool:heroRegen = x_on[X_HEROES] && g_hero[id] == H_REGEN
		if (heroRegen && hp < 150) set_user_health(id, min(hp + 2 + mm_level(id) / 5, 150))
		else if (x_on[X_REGEN] && hp < 100 && now - g_lastHurt[id] > 4.0) set_user_health(id, min(hp + 3, 100))

		if (x_on[X_TIMER] && !is_user_bot(id))
		{
			new map[32]; get_mapname(map, charsmax(map))
			new bool:surf = equali(map, "surf_", 5) != 0
			if (g_timerOn[id] || surf)
			{
				new Float:el = now - g_timerStart[id]
				set_hudmessage(255, 255, 255, -1.0, 0.08, 0, 0.0, 1.1, 0.0, 0.0, 4)
				if (g_bestTime > 0.0) show_hudmessage(id, "Tempo: %02d:%04.1f   (recorde %02d:%04.1f)", floatround(el, floatround_floor) / 60, floatmod(el, 60.0), floatround(g_bestTime, floatround_floor) / 60, floatmod(g_bestTime, 60.0))
				else show_hudmessage(id, "Tempo: %02d:%04.1f", floatround(el, floatround_floor) / 60, floatmod(el, 60.0))
			}
		}
	}
}

Float:floatmod(Float:a, Float:b) { return a - b * float(floatround(a / b, floatround_floor)); }

public fw_PreThink(id)
{
	if (!is_user_alive(id)) return FMRES_IGNORED
	new btn = pev(id, pev_button), old = pev(id, pev_oldbuttons), flags = pev(id, pev_flags)
	new bool:ground = (flags & FL_ONGROUND) != 0

	// paraquedas
	if (x_on[X_PARACHUTE] && (btn & IN_USE) && !ground)
	{
		new Float:v[3]; pev(id, pev_velocity, v)
		if (v[2] < -100.0) { v[2] = -100.0; set_pev(id, pev_velocity, v); }
	}
	// bunny hop automatico
	if (x_on[X_BHOP] && (btn & IN_JUMP) && ground && !is_user_bot(id))
	{
		new Float:v[3]; pev(id, pev_velocity, v)
		v[2] = 250.0
		set_pev(id, pev_velocity, v)
		set_pev(id, pev_gaitsequence, 6)
	}
	// pulo duplo (saltador ganha 1 pulo a mais)
	if (ground) g_jumps[id] = 0
	else if ((btn & IN_JUMP) && !(old & IN_JUMP))
	{
		new maxj = (x_on[X_MULTIJUMP] ? 1 : 0) + ((x_on[X_HEROES] && g_hero[id] == H_JUMP) ? 1 : 0)
		if (g_jumps[id] < maxj)
		{
			g_jumps[id]++
			new Float:v[3]; pev(id, pev_velocity, v)
			v[2] = 270.0
			set_pev(id, pev_velocity, v)
		}
	}
	// reviver aliado: segurar E perto de onde ele morreu
	if (x_on[X_REVIVE] && !is_user_bot(id))
	{
		new target = 0
		if ((btn & IN_USE) && get_cvar_num("mm_mode") < 15) // no battle royale e no prop hunt nao se revive
		{
			new Float:o[3]; pev(id, pev_origin, o)
			new CsTeams:me = cs_get_user_team(id)
			for (new p = 1; p <= 32; p++)
			{
				if (p == id || !g_deadValid[p] || !is_user_connected(p) || is_user_alive(p) || cs_get_user_team(p) != me) continue
				if (get_distance_f(o, g_deadPos[p]) < 80.0) { target = p; break; }
			}
		}
		if (target)
		{
			if (g_reviveTarget[id] != target)
			{
				g_reviveTarget[id] = target
				g_reviveTime[id] = get_gametime()
				message_begin(MSG_ONE, get_user_msgid("BarTime"), _, id); write_short(3); message_end()
			}
			else if (get_gametime() - g_reviveTime[id] >= 3.0)
			{
				g_reviveTarget[id] = 0
				g_deadValid[target] = false
				ExecuteHamB(Ham_CS_RoundRespawn, target)
				engfunc(EngFunc_SetOrigin, target, g_deadPos[target])
				set_user_health(target, 50)
				new a[32], b[32]; get_user_name(id, a, charsmax(a)); get_user_name(target, b, charsmax(b))
				client_print_color(0, id, "^4[Extras]^3 %s^1 reviveu ^3%s", a, b)
			}
		}
		else if (g_reviveTarget[id])
		{
			g_reviveTarget[id] = 0
			message_begin(MSG_ONE, get_user_msgid("BarTime"), _, id); write_short(0); message_end()
		}
	}
	return FMRES_IGNORED
}

/* ---------------- granadas e armas no chao ---------------- */

public fw_SetModel(ent, const model[])
{
	if (!pev_valid(ent) || strlen(model) < 9) return FMRES_IGNORED
	if (x_on[X_NADETRAIL] && containi(model, "grenade.mdl") != -1 && model[7] == 'w')
	{
		new r = 255, g = 80, b = 0
		if (containi(model, "flash") != -1) { r = 255; g = 255; b = 255; }
		else if (containi(model, "smoke") != -1) { r = 0; g = 255; b = 0; }
		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_BEAMFOLLOW)
		write_short(ent); write_short(g_sprTrail)
		write_byte(10); write_byte(4)
		write_byte(r); write_byte(g); write_byte(b); write_byte(200)
		message_end()
	}
	else if (x_on[X_WPNGLOW] && equal(model, "models/w_", 9))
	{
		static cls[16]; pev(ent, pev_classname, cls, charsmax(cls))
		if (equal(cls, "weaponbox"))
		{
			set_pev(ent, pev_renderfx, kRenderFxGlowShell)
			new Float:col[3] = {255.0, 200.0, 0.0}
			set_pev(ent, pev_rendercolor, col)
			set_pev(ent, pev_renderamt, 8.0)
		}
	}
	return FMRES_IGNORED
}

/* ---------------- cronometro kz ---------------- */

public fw_Button(ent, caller, activator, use_type, Float:value)
{
	if (!x_on[X_TIMER] || activator < 1 || activator > 32 || is_user_bot(activator)) return
	new tn[32], tg[32]
	pev(ent, pev_targetname, tn, charsmax(tn)); pev(ent, pev_target, tg, charsmax(tg))
	new bool:start = containi(tn, "start") != -1 || containi(tg, "start") != -1
	new bool:stop = containi(tn, "end") != -1 || containi(tg, "end") != -1 || containi(tn, "stop") != -1 || containi(tg, "stop") != -1
		|| containi(tg, "counter_off") != -1 || containi(tn, "finish") != -1 || containi(tg, "finish") != -1
	if (start)
	{
		g_timerOn[activator] = true
		g_timerStart[activator] = get_gametime()
		client_print(activator, print_center, "Cronometro iniciado!")
	}
	else if (stop && g_timerOn[activator])
	{
		g_timerOn[activator] = false
		new Float:t = get_gametime() - g_timerStart[activator]
		new bool:rec = g_bestTime <= 0.0 || t < g_bestTime
		set_dhudmessage(0, 255, 0, -1.0, 0.25, 0, 0.0, 5.0)
		show_dhudmessage(activator, "CHEGOU! %02d:%04.1f%s", floatround(t, floatround_floor) / 60, floatmod(t, 60.0), rec ? "^nNOVO RECORDE!" : "")
		if (rec) { g_bestTime = t; write_record(t); }
	}
}

Float:read_record()
{
	new map[32]; get_mapname(map, charsmax(map))
	new fp = fopen(g_recfile, "rt")
	if (!fp) return 0.0
	new line[64], m[32], s[16], Float:best = 0.0
	while (!feof(fp))
	{
		fgets(fp, line, charsmax(line))
		parse(line, m, charsmax(m), s, charsmax(s))
		if (equali(m, map)) best = str_to_float(s)
	}
	fclose(fp)
	return best
}

write_record(Float:t)
{
	new map[32]; get_mapname(map, charsmax(map))
	new fp = fopen(g_recfile, "at")
	if (!fp) return
	fprintf(fp, "%s %.2f^n", map, t)   // a ultima linha de cada mapa e o recorde atual
	fclose(fp)
}

public client_putinserver(id)
{
	g_hero[id] = H_NONE
	g_hooking[id] = g_jet[id] = false
	g_deadValid[id] = false
	g_reviveTarget[id] = 0
}
