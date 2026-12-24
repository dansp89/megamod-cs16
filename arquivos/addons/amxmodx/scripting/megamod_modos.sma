/* MegaMod Modos - regras do Battle royale, do Prop hunt e dos chefes das ondas de zumbis.
   Os modos sao escolhidos no plugin principal (/br, /props, /ondas); aqui so se le a cvar mm_mode. */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>

#define MODE_WAVES 8
#define MODE_BR 15
#define MODE_PROPS 16

new g_mode, g_sprBeam, g_msgFade, g_msgShake
new Float:g_spawn[64][3], g_spawnCount
new g_boss, bool:g_brOn, g_brIdle, bool:g_propOn   // chefe atual; partidas de cada modo em andamento

public plugin_precache()
{
	g_sprBeam = precache_model("sprites/laserbeam.spr")
	precache_loot()
	precache_props()
}

public plugin_init()
{
	register_plugin("MegaMod Modos", "1.0", "local")
	register_cvar("mm_ffa", "0")          // 1 = nos ligamos o todos contra todos
	register_cvar("mm_ffa_inf", "0")      // valor original de mp_round_infinite
	register_event("HLTV", "ev_newround", "a", "1=0", "2=0")
	register_logevent("ev_roundstart", 2, "1=Round_Start")
	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_mp5navy", "fw_ShootPre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_deagle", "fw_ShootPre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_mp5navy", "fw_Shoot", 1)
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_deagle", "fw_Shoot", 1)
	register_forward(FM_Touch, "fw_Touch")
	register_forward(FM_PlayerPostThink, "fw_PostThink")
	g_msgFade = get_user_msgid("ScreenFade")
	g_msgShake = get_user_msgid("ScreenShake")
	set_task(0.5, "tick", _, _, _, "b")
}

public plugin_cfg()
{
	static const cls[][] = { "info_player_start", "info_player_deathmatch" }
	for (new c = 0; c < sizeof cls; c++)
	{
		new ent = -1
		while (g_spawnCount < sizeof g_spawn && (ent = engfunc(EngFunc_FindEntityByString, ent, "classname", cls[c])) > 0)
			pev(ent, pev_origin, g_spawn[g_spawnCount++])
	}
}

human()
{
	for (new id = 1; id <= 32; id++) if (is_user_connected(id) && !is_user_bot(id) && _:cs_get_user_team(id) >= 1 && _:cs_get_user_team(id) <= 2) return id
	return 0
}

fade(id, Float:secs, r, g, b, a, bool:hold)
{
	message_begin(MSG_ONE, g_msgFade, _, id)
	write_short(1 << 11); write_short(hold ? clamp(floatround(secs * 4096.0), 0, 65535) : 0); write_short(0)
	write_byte(r); write_byte(g); write_byte(b); write_byte(a)
	message_end()
}

shake(id)
{
	message_begin(MSG_ONE, g_msgShake, _, id)
	write_short(6 << 12); write_short(1 << 12); write_short(80 << 8)
	message_end()
}

public ev_newround()
{
	g_mode = get_cvar_num("mm_mode")
	loot_clear()
	props_clear()
	g_boss = 0
	g_brOn = false; g_brIdle = 0
	remove_task(77001); remove_task(77002); remove_task(77003)
	if (g_mode == MODE_BR) set_task(0.8, "br_setup", 77001)
	else if (g_mode == MODE_PROPS) set_task(0.4, "props_teams", 77002)
}

public ev_roundstart()
{
	if (g_mode == MODE_WAVES && get_cvar_num("mm_wavebosses") && get_cvar_num("mm_wave") % 5 == 0) set_task(1.5, "boss_make", 77003)
}

public tick()
{
	g_mode = get_cvar_num("mm_mode")
	ffa_sync()
	switch (g_mode)
	{
		case MODE_BR: br_tick()
		case MODE_PROPS: props_tick()
		case MODE_WAVES: boss_tick()
	}
}

public fw_Killed(victim, attacker, gib)
{
	if (victim == g_boss) boss_dead(attacker)
	if (g_mode == MODE_PROPS)
	{
		prop_remove(victim)
		if (attacker >= 1 && attacker <= 32 && attacker != victim && is_user_alive(attacker) && cs_get_user_team(attacker) == CS_TEAM_CT)
			set_user_health(attacker, min(get_user_health(attacker) + 25, 150))
	}
}

public client_disconnected(id)
{
	prop_remove(id)
	if (id == g_boss) g_boss = 0
}

/* ======================================================================
   BATTLE ROYALE
   Com ReGameDLL (mp_freeforall) e todos contra todos; sem ela, time contra time.
   ====================================================================== */

#define ZONE_WAIT 20.0    // segundos ate a zona comecar a fechar
#define ZONE_TIME 150.0   // segundos ate a zona sumir
new Float:g_zone[3], Float:g_zoneMax, Float:g_zoneStart, bool:g_brHurt

/* arma, modelo, municao */
new const LootWpn[][] = { "weapon_ak47", "weapon_m4a1", "weapon_awp", "weapon_m3", "weapon_mp5navy", "weapon_p90", "weapon_famas", "weapon_galil", "weapon_scout", "weapon_m249" }
new const LootMdl[][] = { "models/w_ak47.mdl", "models/w_m4a1.mdl", "models/w_awp.mdl", "models/w_m3.mdl", "models/w_mp5.mdl", "models/w_p90.mdl", "models/w_famas.mdl", "models/w_galil.mdl", "models/w_scout.mdl", "models/w_m249.mdl" }
new const LootAmmo[] = { 90, 90, 20, 24, 90, 100, 90, 90, 30, 100 }
enum { LOOT_KIT = 20, LOOT_VEST, LOOT_NADE }
#define PRIMARY_BITS ((1<<CSW_SCOUT)|(1<<CSW_XM1014)|(1<<CSW_MAC10)|(1<<CSW_AUG)|(1<<CSW_UMP45)|(1<<CSW_SG550)|(1<<CSW_GALIL)|(1<<CSW_FAMAS)|(1<<CSW_AWP)|(1<<CSW_MP5NAVY)|(1<<CSW_M249)|(1<<CSW_M3)|(1<<CSW_M4A1)|(1<<CSW_TMP)|(1<<CSW_G3SG1)|(1<<CSW_SG552)|(1<<CSW_AK47)|(1<<CSW_P90))

precache_loot()
{
	for (new i = 0; i < sizeof LootMdl; i++) precache_model(LootMdl[i])
	precache_model("models/w_medkit.mdl"); precache_model("models/w_kevlar.mdl"); precache_model("models/w_hegrenade.mdl")
}

/* liga/desliga o todos contra todos junto com o modo, devolvendo o valor antigo ao sair */
ffa_sync()
{
	if (!cvar_exists("mp_freeforall")) return
	new v[16]
	if (g_mode == MODE_BR && !(get_cvar_num("mm_ffa") && get_cvar_num("mp_freeforall")))
	{
		if (!get_cvar_num("mm_ffa"))
		{
			get_cvar_string("mp_round_infinite", v, charsmax(v))
			set_cvar_string("mm_ffa_inf", v)
		}
		set_cvar_num("mm_ffa", 1)
		set_cvar_num("mp_freeforall", 1)
		set_cvar_string("mp_round_infinite", "1")
	}
	else if (g_mode != MODE_BR && get_cvar_num("mm_ffa"))
	{
		get_cvar_string("mm_ffa_inf", v, charsmax(v))
		set_cvar_string("mp_round_infinite", v[0] ? v : "0")
		set_cvar_num("mp_freeforall", 0)
		set_cvar_num("mm_ffa", 0)
	}
}

/* ponto alcancavel: anda a partir de um nascimento, em linhas livres e sempre com chao embaixo */
bool:random_point(Float:out[3])
{
	if (!g_spawnCount) return false
	new Float:p[3], Float:q[3], Float:n[3], Float:fr, tr = create_tr2()
	p = g_spawn[random(g_spawnCount)]
	new hops = random_num(4, 12), bool:moved
	for (new h = 0; h < hops; h++)
	{
		new Float:yaw = random_float(0.0, 360.0), Float:len = random_float(200.0, 900.0)
		q[0] = p[0] + floatcos(yaw, degrees) * len; q[1] = p[1] + floatsin(yaw, degrees) * len; q[2] = p[2] + 18.0
		new Float:s[3]; s = p; s[2] += 18.0
		engfunc(EngFunc_TraceHull, s, q, IGNORE_MONSTERS, HULL_HUMAN, 0, tr)
		if (get_tr2(tr, TR_StartSolid) || get_tr2(tr, TR_AllSolid)) continue
		get_tr2(tr, TR_flFraction, fr)
		if (len * fr < 80.0) continue
		for (new i = 0; i < 2; i++) q[i] = s[i] + (q[i] - s[i]) * fr * 0.9
		new Float:d[3]; d = q; d[2] -= 400.0
		engfunc(EngFunc_TraceHull, q, d, IGNORE_MONSTERS, HULL_HUMAN, 0, tr)
		get_tr2(tr, TR_flFraction, fr); get_tr2(tr, TR_vecPlaneNormal, n)
		if (get_tr2(tr, TR_StartSolid) || fr >= 1.0 || n[2] < 0.7) continue
		get_tr2(tr, TR_vecEndPos, q)
		if (engfunc(EngFunc_PointContents, q) != CONTENTS_EMPTY) continue
		p = q; p[2] += 1.0; moved = true
	}
	free_tr2(tr)
	out = p
	return moved
}

public br_setup()
{
	new pl[32], n; get_players(pl, n, "a")
	if (n < 2 || g_mode != MODE_BR) return
	new bool:ffa = get_cvar_num("mm_ffa") != 0

	if (!random_point(g_zone)) g_zone = g_spawn[0]
	g_zoneMax = 1200.0
	for (new i = 0; i < g_spawnCount; i++) g_zoneMax = floatmax(g_zoneMax, dist2d(g_spawn[i], g_zone) + 500.0)
	g_zoneMax = floatmin(g_zoneMax, 5000.0)

	new Float:p[3]
	for (new i = 0; i < n; i++)
	{
		// todos contra todos: espalha os jogadores (longe uns dos outros quando der)
		if (!ffa) break
		new Float:best[3], Float:bestD = -1.0
		for (new t = 0; t < 6; t++)
		{
			if (!random_point(p)) continue
			new Float:d = 99999.0, Float:o[3]
			for (new j = 0; j < i; j++) { pev(pl[j], pev_origin, o); d = floatmin(d, get_distance_f(o, p)); }
			if (d > bestD) { bestD = d; best = p; }
		}
		if (bestD > 60.0) { engfunc(EngFunc_SetOrigin, pl[i], best); set_pev(pl[i], pev_velocity, Float:{0.0, 0.0, 0.0}); }
	}
	new loot = min(12 + 2 * n, 40)
	for (new i = 0; i < loot; i++)
	{
		if (!random_point(p)) continue
		new r = random(10)
		loot_make(p, r < 7 ? random(sizeof LootWpn) : r == 7 ? LOOT_KIT : r == 8 ? LOOT_VEST : LOOT_NADE)
	}
	g_zoneStart = get_gametime()
	g_brOn = true
	set_dhudmessage(255, 140, 0, -1.0, 0.25, 0, 0.0, 5.0)
	show_dhudmessage(0, "BATTLE ROYALE%s^nPegue armas. A zona fecha em %d s", ffa ? ": TODOS CONTRA TODOS" : "", floatround(ZONE_WAIT))
}

Float:dist2d(const Float:a[3], const Float:b[3])
{
	new Float:x = a[0] - b[0], Float:y = a[1] - b[1]
	return floatsqroot(x * x + y * y)
}

loot_make(const Float:p[3], kind)
{
	new ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "info_target"))
	if (!pev_valid(ent)) return
	set_pev(ent, pev_classname, "mm_loot")
	if (kind < sizeof LootWpn) engfunc(EngFunc_SetModel, ent, LootMdl[kind])
	else engfunc(EngFunc_SetModel, ent, kind == LOOT_KIT ? "models/w_medkit.mdl" : kind == LOOT_VEST ? "models/w_kevlar.mdl" : "models/w_hegrenade.mdl")
	new Float:mins[3] = {-16.0, -16.0, 0.0}, Float:maxs[3] = {16.0, 16.0, 16.0}
	engfunc(EngFunc_SetSize, ent, mins, maxs)
	set_pev(ent, pev_solid, SOLID_TRIGGER)
	set_pev(ent, pev_movetype, MOVETYPE_TOSS)
	engfunc(EngFunc_SetOrigin, ent, p)
	set_pev(ent, pev_iuser1, kind)
	set_pev(ent, pev_renderfx, kRenderFxGlowShell)
	new Float:col[3] = {255.0, 180.0, 0.0}
	if (kind == LOOT_KIT) { col[0] = 0.0; col[1] = 255.0; }
	else if (kind >= LOOT_VEST) { col[0] = 60.0; col[1] = 120.0; col[2] = 255.0; }
	set_pev(ent, pev_rendercolor, col)
	set_pev(ent, pev_renderamt, 12.0)
}

loot_clear()
{
	new ent
	while ((ent = engfunc(EngFunc_FindEntityByString, -1, "classname", "mm_loot")) > 0) engfunc(EngFunc_RemoveEntity, ent)
}

public fw_Touch(ent, id)
{
	if (g_mode != MODE_BR || id < 1 || id > 32 || !pev_valid(ent) || !is_user_alive(id)) return FMRES_IGNORED
	static cls[16]; pev(ent, pev_classname, cls, charsmax(cls))
	if (!equal(cls, "mm_loot")) return FMRES_IGNORED
	new kind = pev(ent, pev_iuser1)
	if (kind < sizeof LootWpn)
	{
		if (pev(id, pev_weapons) & PRIMARY_BITS) return FMRES_IGNORED // largue a sua (G) para trocar
		give_item(id, LootWpn[kind])
		cs_set_user_bpammo(id, get_weaponid(LootWpn[kind]), LootAmmo[kind])
	}
	else if (kind == LOOT_KIT)
	{
		if (get_user_health(id) >= 100) return FMRES_IGNORED
		set_user_health(id, min(get_user_health(id) + 50, 100))
		client_cmd(id, "spk items/smallmedkit1")
	}
	else if (kind == LOOT_VEST) cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
	else
	{
		if (pev(id, pev_weapons) & (1 << CSW_HEGRENADE)) return FMRES_IGNORED
		give_item(id, "weapon_hegrenade")
	}
	engfunc(EngFunc_RemoveEntity, ent)
	return FMRES_IGNORED
}

br_tick()
{
	if (!g_brOn)
	{
		// a rodada comecou sem gente suficiente (mapa acabou de carregar): recomeca quando houver
		new all[32], c; get_players(all, c)
		if (++g_brIdle >= 20 && c >= 2 && human()) { g_brIdle = 0; server_cmd("sv_restart 1"); }
		return
	}
	new pl[32], n, bool:humans, Float:now = get_gametime()
	get_players(pl, n, "a")
	for (new i = 0; i < n; i++) if (!is_user_bot(pl[i])) humans = true

	if (get_cvar_num("mm_ffa") && n <= 1)
	{
		g_brOn = false
		set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 5.0)
		if (n)
		{
			new nm[32]; get_user_name(pl[0], nm, charsmax(nm))
			show_dhudmessage(0, "%s VENCEU O BATTLE ROYALE!", nm)
			if (!is_user_bot(pl[0])) server_cmd("mm_addxp 300 %d", pl[0])
		}
		else show_dhudmessage(0, "NINGUEM SOBREVIVEU!")
		server_cmd("sv_restart 5")
		return
	}
	// sem humanos vivos, acelera para voce nao ficar esperando
	if (!humans) g_zoneStart -= 3.0
	new Float:t = floatclamp((now - g_zoneStart - ZONE_WAIT) / ZONE_TIME, 0.0, 1.0)
	new Float:r = g_zoneMax * (1.0 - t)

	g_brHurt = g_brHurt ? false : true // dano uma vez por segundo
	for (new i = 0; i < n; i++)
	{
		new id = pl[i], Float:o[3]; pev(id, pev_origin, o)
		new bool:outside = dist2d(o, g_zone) > r
		if (!is_user_bot(id))
		{
			zone_wall(id, o, r)
			set_hudmessage(255, outside ? 40 : 200, outside ? 40 : 80, -1.0, 0.03, 0, 0.0, 0.7, 0.0, 0.0, 3)
			show_hudmessage(id, "BATTLE ROYALE   Vivos: %d   Zona: %d m%s", n, floatround(r / 39.37), outside ? "^nVOCE ESTA FORA DA ZONA!" : "")
		}
		if (outside && g_brHurt)
		{
			new Float:dmg = is_user_bot(id) ? (humans ? 3.0 : 20.0) : 5.0
			if (t >= 1.0) dmg = 15.0
			ExecuteHamB(Ham_TakeDamage, id, 0, 0, dmg, DMG_GENERIC)
		}
	}
}

/* parede de luz: colunas no trecho da borda mais perto de voce */
zone_wall(id, const Float:o[3], Float:r)
{
	new Float:d = dist2d(o, g_zone)
	if (r < 60.0 || floatabs(d - r) > 1500.0) return
	new Float:a = floatatan2(o[1] - g_zone[1], o[0] - g_zone[0], degrees)
	new Float:step = floatclamp(130.0 / r * 57.3, 1.0, 30.0)
	for (new k = -5; k <= 5; k++)
	{
		new Float:b = a + step * float(k)
		new Float:x = g_zone[0] + floatcos(b, degrees) * r, Float:y = g_zone[1] + floatsin(b, degrees) * r
		message_begin(MSG_ONE_UNRELIABLE, SVC_TEMPENTITY, _, id)
		write_byte(TE_BEAMPOINTS)
		engfunc(EngFunc_WriteCoord, x); engfunc(EngFunc_WriteCoord, y); engfunc(EngFunc_WriteCoord, o[2] - 120.0)
		engfunc(EngFunc_WriteCoord, x); engfunc(EngFunc_WriteCoord, y); engfunc(EngFunc_WriteCoord, o[2] + 260.0)
		write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(6); write_byte(40); write_byte(0)
		write_byte(255); write_byte(60); write_byte(0); write_byte(150); write_byte(0)
		message_end()
	}
}

/* ======================================================================
   PROP HUNT: TRs viram objetos, CTs cacam. Os bots ficam no time contrario ao seu.
   ====================================================================== */

#define PROP_HIDE 20.0     // segundos para se esconder
#define PROP_TIME 180.0    // depois disso os objetos vencem
new const PropMdl[][] = { "models/filecabinet.mdl", "models/mbarrel.mdl", "models/mil_crate.mdl", "models/can.mdl", "models/bin.mdl", "models/bush.mdl", "models/pallet.mdl", "models/chick.mdl", "models/winebottle.mdl", "models/w_backpack.mdl" }
new bool:g_propHas[sizeof PropMdl], g_propEnt[33], g_propKind[33]
new Float:g_propStart, bool:g_propFreed, Float:g_taunt
new g_tauntSnd[32], bool:g_hit[33], g_clip[33]

precache_props()
{
	for (new i = 0; i < sizeof PropMdl; i++)
		if (file_exists(PropMdl[i], true)) { precache_model(PropMdl[i]); g_propHas[i] = true; } // so os que este jogo tem
	static const snd[][] = { "misc/sheep.wav", "misc/cow.wav", "items/medshot4.wav" }
	new f[48]
	for (new i = 0; i < sizeof snd; i++)
	{
		formatex(f, charsmax(f), "sound/%s", snd[i])
		if (file_exists(f, true)) { precache_sound(snd[i]); copy(g_tauntSnd, charsmax(g_tauntSnd), snd[i]); break; }
	}
}

next_prop(k)
{
	for (new i = 1; i <= sizeof PropMdl; i++) if (g_propHas[(k + i) % sizeof PropMdl]) return (k + i) % sizeof PropMdl
	return -1
}

public props_teams()
{
	new h = human()
	if (!h || g_mode != MODE_PROPS) return
	new CsTeams:botTeam = cs_get_user_team(h) == CS_TEAM_T ? CS_TEAM_CT : CS_TEAM_T
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_connected(id) || !is_user_bot(id)) continue
		if (cs_get_user_team(id) == botTeam || _:cs_get_user_team(id) < 1 || _:cs_get_user_team(id) > 2) continue
		cs_set_user_team(id, botTeam)
		if (is_user_alive(id)) ExecuteHamB(Ham_CS_RoundRespawn, id)
	}
	set_task(0.8, "props_setup", 77002)
}

public props_setup()
{
	if (g_mode != MODE_PROPS) return
	g_propStart = get_gametime(); g_propOn = true; g_propFreed = false
	g_taunt = g_propStart + PROP_HIDE + 15.0
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id)) continue
		if (cs_get_user_team(id) == CS_TEAM_T)
		{
			g_propKind[id] = next_prop(random(sizeof PropMdl))
			prop_make(id)
			if (!is_user_bot(id)) client_print_color(id, print_team_default, "^4[Prop hunt]^1 Voce e um objeto! Aperte ^3E^1 para trocar de objeto e fique parado.")
		}
		else
		{
			hold(id, true)
			if (!is_user_bot(id)) { fade(id, 15.0, 0, 0, 0, 255, true); client_print_color(id, print_team_default, "^4[Prop hunt]^1 Os objetos estao se escondendo. Cada tiro errado tira 2 de vida; cada captura devolve 25."); }
		}
	}
}

hold(id, bool:on)
{
	new fl = pev(id, pev_flags)
	set_pev(id, pev_flags, on ? fl | FL_FROZEN : fl & ~FL_FROZEN)
}

prop_make(id)
{
	prop_remove(id)
	if (g_propKind[id] < 0) return
	new ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "info_target"))
	if (!pev_valid(ent)) return
	set_pev(ent, pev_classname, "mm_prop")
	engfunc(EngFunc_SetModel, ent, PropMdl[g_propKind[id]])
	set_pev(ent, pev_solid, SOLID_NOT)
	set_pev(ent, pev_movetype, MOVETYPE_NOCLIP)
	g_propEnt[id] = ent
	set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, 0)
	set_user_footsteps(id, 1)
}

prop_remove(id)
{
	if (!g_propEnt[id]) return
	if (pev_valid(g_propEnt[id])) engfunc(EngFunc_RemoveEntity, g_propEnt[id])
	g_propEnt[id] = 0
	if (is_user_connected(id)) { set_user_footsteps(id, 0); set_user_rendering(id); }
}

props_clear()
{
	for (new id = 1; id <= 32; id++) { prop_remove(id); if (g_propOn && is_user_connected(id)) hold(id, false); }
	g_propOn = false
}

/* o objeto acompanha o jogador invisivel; quem leva o tiro e o jogador */
public fw_PostThink(id)
{
	if (!g_propOn || !g_propEnt[id] || !is_user_alive(id) || !pev_valid(g_propEnt[id])) return FMRES_IGNORED
	new Float:o[3], Float:v[3], Float:a[3]
	pev(id, pev_origin, o)
	o[2] -= (pev(id, pev_flags) & FL_DUCKING) ? 18.0 : 36.0
	engfunc(EngFunc_SetOrigin, g_propEnt[id], o)
	pev(id, pev_velocity, v)
	if (v[0] * v[0] + v[1] * v[1] > 100.0) // so gira quando anda
	{
		pev(id, pev_v_angle, a); a[0] = 0.0; a[2] = 0.0
		set_pev(g_propEnt[id], pev_angles, a)
	}
	if (!is_user_bot(id) && (pev(id, pev_button) & IN_USE) && !(pev(id, pev_oldbuttons) & IN_USE))
	{
		g_propKind[id] = next_prop(g_propKind[id])
		if (g_propKind[id] >= 0) engfunc(EngFunc_SetModel, g_propEnt[id], PropMdl[g_propKind[id]])
	}
	return FMRES_IGNORED
}

props_tick()
{
	if (!g_propOn) return
	new Float:el = get_gametime() - g_propStart, left
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id)) continue
		if (cs_get_user_team(id) != CS_TEAM_T)
		{
			if (!g_propFreed && !is_user_bot(id)) fade(id, 0.8, 0, 0, 0, 255, true) // cacador de olhos vendados
			continue
		}
		left++
		if (g_propEnt[id]) set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, 0) // outros efeitos nao revelam
	}
	if (!g_propFreed && el >= PROP_HIDE)
	{
		g_propFreed = true
		for (new id = 1; id <= 32; id++)
		{
			if (!is_user_alive(id)) continue
			if (cs_get_user_team(id) == CS_TEAM_CT) hold(id, false)
			else if (is_user_bot(id)) hold(id, true) // bot escondido fica parado como um objeto
		}
		set_dhudmessage(255, 80, 0, -1.0, 0.25, 0, 0.0, 3.0)
		show_dhudmessage(0, "CACADORES LIBERADOS!")
	}
	if (g_propFreed && get_gametime() >= g_taunt)
	{
		g_taunt = get_gametime() + 15.0
		new pl[32], n; get_players(pl, n, "ae", "TERRORIST")
		if (n && g_tauntSnd[0]) emit_sound(pl[random(n)], CHAN_AUTO, g_tauntSnd, VOL_NORM, ATTN_NORM, 0, PITCH_NORM)
	}
	set_hudmessage(255, 200, 80, -1.0, 0.03, 0, 0.0, 0.7, 0.0, 0.0, 3)
	if (!g_propFreed) show_hudmessage(0, "PROP HUNT   Esconder: %d s", floatround(PROP_HIDE - el))
	else show_hudmessage(0, "PROP HUNT   Objetos: %d   Tempo: %d s", left, max(0, floatround(PROP_HIDE + PROP_TIME - el)))

	if (left && el > PROP_HIDE + PROP_TIME)
	{
		g_propOn = false
		set_dhudmessage(0, 255, 0, -1.0, 0.25, 0, 0.0, 4.0)
		show_dhudmessage(0, "OS OBJETOS VENCERAM!")
		for (new id = 1; id <= 32; id++) if (is_user_alive(id) && cs_get_user_team(id) == CS_TEAM_CT) user_kill(id, 1)
	}
}

/* cacador: tiro que nao acerta objeto custa vida (so conta se a bala saiu mesmo) */
public fw_ShootPre(ent)
{
	if (!g_propOn) return
	new id = get_pdata_cbase(ent, 41, 4)
	if (id < 1 || id > 32) return
	g_hit[id] = false
	g_clip[id] = cs_get_weapon_ammo(ent)
}

public fw_Shoot(ent)
{
	if (!g_propOn) return
	new id = get_pdata_cbase(ent, 41, 4)
	if (id < 1 || id > 32 || !is_user_alive(id) || is_user_bot(id) || cs_get_user_team(id) != CS_TEAM_CT) return
	if (g_hit[id] || cs_get_weapon_ammo(ent) >= g_clip[id]) return
	set_user_health(id, max(1, get_user_health(id) - 2))
}

public fw_DmgPre(victim, inflictor, attacker, Float:dmg, bits)
{
	if (!g_propOn || attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker)) return HAM_IGNORED
	if (cs_get_user_team(attacker) == CS_TEAM_T) return HAM_SUPERCEDE // objeto nao ataca
	g_hit[attacker] = true
	return HAM_IGNORED
}

/* ======================================================================
   CHEFES DAS ONDAS: a cada 5 ondas um bot vira chefe com um poder
   ====================================================================== */

enum { B_BRUTE, B_SCREAM, B_TOXIC, B_SUMMON, B_COUNT }
new const BossName[B_COUNT][] = { "BRUTO (salta e esmaga)", "GRITADOR (atordoa)", "TOXICO (nao chegue perto)", "INVOCADOR (revive zumbis)" }
new const BossColor[B_COUNT][3] = { {255, 80, 0}, {160, 0, 255}, {0, 255, 60}, {0, 160, 255} }
new g_bossKind, g_bossMax, Float:g_bossNext, bool:g_bossAir

public boss_make()
{
	new pl[32], n; get_players(pl, n, "ad")
	if (!n || g_mode != MODE_WAVES) return
	g_boss = pl[random(n)]
	g_bossKind = random(B_COUNT)
	g_bossMax = 1200 + 250 * get_cvar_num("mm_wave")
	g_bossNext = get_gametime() + 4.0; g_bossAir = false
	set_user_health(g_boss, g_bossMax)
	set_user_rendering(g_boss, kRenderFxGlowShell, BossColor[g_bossKind][0], BossColor[g_bossKind][1], BossColor[g_bossKind][2], kRenderNormal, 35)
	set_dhudmessage(255, 40, 40, -1.0, 0.22, 0, 0.0, 5.0)
	show_dhudmessage(0, "CHEFE DA ONDA %d^n%s", get_cvar_num("mm_wave"), BossName[g_bossKind])
	client_cmd(0, "spk ^"vox/(p80) warning _comma danger^"")
}

boss_dead(killer)
{
	g_boss = 0
	set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 4.0)
	show_dhudmessage(0, "O CHEFE CAIU!^n+250 XP  +10 pontos")
	if (killer < 1 || killer > 32 || !is_user_connected(killer) || is_user_bot(killer)) return
	server_cmd("mm_addxp 250 %d", killer)
	server_cmd("mm_addpoints %d 10", killer)
}

boss_tick()
{
	if (!g_boss || !is_user_alive(g_boss)) return
	new hp = get_user_health(g_boss), bar[24], filled = clamp(hp * 20 / max(g_bossMax, 1), 0, 20)
	for (new i = 0; i < 20; i++) bar[i] = i < filled ? '|' : '.'
	set_hudmessage(255, 80, 80, -1.0, 0.04, 0, 0.0, 0.7, 0.0, 0.0, 4)
	show_hudmessage(0, "%s  [%s]  %d HP", BossName[g_bossKind], bar, hp)

	new Float:now = get_gametime(), Float:bo[3], Float:o[3]
	pev(g_boss, pev_origin, bo)
	if (g_bossKind == B_BRUTE && g_bossAir && (pev(g_boss, pev_flags) & FL_ONGROUND))
	{
		g_bossAir = false
		hurt_near(bo, 220.0, 20.0, true)
	}
	if (g_bossKind == B_TOXIC) hurt_near(bo, 250.0, 4.0, false)
	if (now < g_bossNext) return
	switch (g_bossKind)
	{
		case B_BRUTE:
		{
			new t = nearest(bo)
			g_bossNext = now + 5.0
			if (!t) return
			pev(t, pev_origin, o)
			new Float:v[3], Float:d = get_distance_f(bo, o)
			if (d < 150.0 || d > 1200.0) return
			for (new i = 0; i < 2; i++) v[i] = (o[i] - bo[i]) / d * 700.0
			v[2] = 320.0
			set_pev(g_boss, pev_velocity, v)
			g_bossAir = true
		}
		case B_SCREAM:
		{
			g_bossNext = now + 8.0
			for (new id = 1; id <= 32; id++)
			{
				if (!is_user_alive(id) || is_user_bot(id)) continue
				pev(id, pev_origin, o)
				if (get_distance_f(bo, o) > 800.0) continue
				shake(id); fade(id, 0.0, 160, 0, 255, 140, false)
				client_cmd(id, "spk ambience/siren")
			}
		}
		case B_SUMMON:
		{
			g_bossNext = now + 10.0
			for (new id = 1; id <= 32; id++)
			{
				if (!is_user_connected(id) || !is_user_bot(id) || is_user_alive(id) || cs_get_user_team(id) != CS_TEAM_T) continue
				ExecuteHamB(Ham_CS_RoundRespawn, id) // o plugin principal o equipa como zumbi da onda
				client_print(0, print_center, "O chefe reviveu um zumbi!")
				break
			}
		}
	}
}

nearest(const Float:from[3])
{
	new best, Float:bd = 99999.0, Float:o[3]
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id) || cs_get_user_team(id) != CS_TEAM_CT) continue
		pev(id, pev_origin, o)
		new Float:d = get_distance_f(from, o)
		if (d < bd) { bd = d; best = id; }
	}
	return best
}

hurt_near(const Float:from[3], Float:radius, Float:dmg, bool:quake)
{
	new Float:o[3]
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id) || cs_get_user_team(id) != CS_TEAM_CT) continue
		pev(id, pev_origin, o)
		if (get_distance_f(from, o) > radius) continue
		if (quake && !is_user_bot(id)) shake(id)
		ExecuteHamB(Ham_TakeDamage, id, g_boss, g_boss, dmg, DMG_GENERIC)
		if (!g_boss) return
	}
}
