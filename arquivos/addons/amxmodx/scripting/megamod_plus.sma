/* MegaMod Plus - missoes diarias, chefoes, bots que se adaptam, eventos aleatorios,
   armas especiais, placar de fim de partida e gravacao da ultima rodada.
   Abrir: /plus no chat (ou pelo /menu). Tudo com liga/desliga. */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>
#include "megamod_tiro.inc"

enum _:PFeat { P_MISSIONS, P_ADAPTIVE, P_BOSS, P_EVENTS, P_SPECIAL, P_SCORE, P_REPLAY, P_ONESHOT, P_MOON, P_VAMPIRE, P_HEADSHOTFX }
new const PName[PFeat][] = {
	"Missoes diarias (/missoes)", "Bots se adaptam a voce (dificuldade automatica)", "Chefao a cada 4 rodadas",
	"Evento maluco a cada rodada", "Armas especiais (/armas)", "Placar de fim de partida (/placar)",
	"Gravar a ultima rodada (/replay)", "Um tiro mata (sempre)", "Gravidade da Lua (sempre)", "Vampiro: matar cura 30 de vida",
	"Explosao de cabeca no headshot"
}
new const bool:PDefault[PFeat] = { true, true, true, false, true, true, false, false, false, false, true }
new bool:p_on[PFeat], p_cfg[128]

/* ---------------- estado ---------------- */
new g_round
new g_humWin, g_humLose            // sequencia de vitorias/derrotas do time humano
new g_boss, g_bossMaxHp
new g_event = -1
new g_special[33]
new g_sKills[33], g_sDeaths[33], g_sHs[33], g_sDmg[33], g_wpnKills[33][32], g_roundKills[33]
new g_hpPre[33]
new g_sprBeam, g_sprExplo, g_sprBlood

/* ---------------- missoes ---------------- */
enum { MT_KILLS, MT_HS, MT_KNIFE, MT_WEAPON, MT_WINS, MT_MULTI }
// m_wpn: arma exigida (MT_WEAPON) ou kills na mesma rodada (MT_MULTI)
enum _:Mission { m_type, m_goal, m_wpn, m_desc[48] }
new const MISSIONS[][Mission] = {
	{ MT_KILLS,  25, 0,          "Mate 25 inimigos" },
	{ MT_KILLS,  50, 0,          "Mate 50 inimigos" },
	{ MT_HS,     10, 0,          "Faca 10 headshots" },
	{ MT_HS,     25, 0,          "Faca 25 headshots" },
	{ MT_KNIFE,   3, 0,          "Mate 3 na faca" },
	{ MT_WEAPON, 15, CSW_AK47,   "Mate 15 com AK-47" },
	{ MT_WEAPON, 15, CSW_M4A1,   "Mate 15 com M4A1" },
	{ MT_WEAPON, 10, CSW_AWP,    "Mate 10 com AWP" },
	{ MT_WEAPON, 10, CSW_DEAGLE, "Mate 10 com Desert Eagle" },
	{ MT_WEAPON,  8, CSW_SCOUT,  "Mate 8 com Scout" },
	{ MT_WINS,    8, 0,          "Venca 8 rodadas" },
	{ MT_MULTI,   3, 3,          "Mate 3 numa mesma rodada (3x)" },
	{ MT_MULTI,   1, 5,          "Mate 5 numa mesma rodada" }
}
new g_mis[3], g_misProg[3], bool:g_misDone[3], g_misDay, g_misFile[128]

/* ---------------- eventos malucos ---------------- */
enum { EV_MOON, EV_PISTOL, EV_ONESHOT, EV_VAMP, EV_DARK, EV_SPEED, EV_HP, EV_COUNT }
new const EvName[EV_COUNT][] = { "GRAVIDADE DA LUA", "SO PISTOLAS", "UM TIRO MATA", "VAMPIROS (matar cura)", "ESCURIDAO", "TODOS RAPIDOS", "500 DE VIDA PARA TODOS" }

/* ---------------- armas especiais ---------------- */
enum { SP_NONE, SP_LAUNCHER, SP_RAY, SP_CROSSBOW, SP_COUNT }
new const SpName[SP_COUNT][] = { "", "Lanca-granadas (M3)", "Arma de raio (Scout)", "Besta explosiva (USP)" }
new const SpWeapon[SP_COUNT][] = { "", "weapon_m3", "weapon_scout", "weapon_usp" }
new const SpCsw[SP_COUNT] = { 0, CSW_M3, CSW_SCOUT, CSW_USP }

public plugin_precache()
{
	g_sprBeam = precache_model("sprites/laserbeam.spr")
	g_sprExplo = precache_model("sprites/zerogxplode.spr")
	g_sprBlood = precache_model("sprites/blood.spr")
	precache_model("models/grenade.mdl")
	precache_model("models/rpgrocket.mdl")
}

public plugin_init()
{
	register_plugin("MegaMod Plus", "1.0", "local")
	register_clcmd("megamod_plus", "cmd_menu")
	register_clcmd("say /plus", "cmd_menu"); register_clcmd("mm_plus", "cmd_menu")
	register_clcmd("say /missoes", "cmd_missions"); register_clcmd("mm_missoes", "cmd_missions")
	register_clcmd("say /armas", "cmd_special"); register_clcmd("mm_armas", "cmd_special")
	register_clcmd("say /placar", "cmd_score"); register_clcmd("mm_placar", "cmd_score")
	register_clcmd("say /replay", "cmd_replay"); register_clcmd("mm_replay", "cmd_replay")

	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPre")
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPost", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	RegisterHam(Ham_Spawn, "player", "fw_Spawn", 1)
	RegisterHam(Ham_CS_Player_ResetMaxSpeed, "player", "fw_Speed", 1)
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_m3", "shot_pre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_scout", "shot_pre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_usp", "shot_pre")
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_m3", "fw_Shoot", 1)
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_scout", "fw_Shoot", 1)
	RegisterHam(Ham_Weapon_PrimaryAttack, "weapon_usp", "fw_Shoot", 1)
	register_forward(FM_Touch, "fw_Touch")
	register_event("DeathMsg", "ev_death", "a")
	register_event("HLTV", "ev_newround", "a", "1=0", "2=0")
	register_event("30", "ev_intermission", "a")
	register_logevent("ev_roundstart", 2, "1=Round_Start")
	register_logevent("ev_roundend", 2, "1=Round_End")
	register_logevent("ev_ctwin", 6, "3=CTs_Win")
	register_logevent("ev_twin", 6, "3=Terrorists_Win")

	register_srvcmd("mm_save_all", "srv_save_all")
	register_srvcmd("mm_reload_all", "srv_reload_all")
	set_task(0.5, "tick", _, _, _, "b")
}

public plugin_cfg()
{
	get_configsdir(p_cfg, charsmax(p_cfg))
	copy(g_misFile, charsmax(g_misFile), p_cfg)
	add(p_cfg, charsmax(p_cfg), "/megamod_plus_save.txt")
	add(g_misFile, charsmax(g_misFile), "/megamod_missoes.txt")
	load_cfg()
	load_missions()
	apply_always()
}

public srv_save_all() { save_cfg(); return PLUGIN_CONTINUE; }
public srv_reload_all() { load_cfg(); load_missions(); apply_always(); return PLUGIN_CONTINUE; }

/* ---------------- configuracao ---------------- */

load_cfg()
{
	for (new f = 0; f < PFeat; f++) p_on[f] = PDefault[f]
	new fp = fopen(p_cfg, "rt")
	if (!fp) return
	new bits[64]; fgets(fp, bits, charsmax(bits)); fclose(fp); trim(bits)
	for (new f = 0; f < PFeat && bits[f]; f++) p_on[f] = (bits[f] == '1')
}

save_cfg()
{
	new bits[64]
	for (new f = 0; f < PFeat; f++) bits[f] = p_on[f] ? '1' : '0'
	bits[PFeat] = 0
	new fp = fopen(p_cfg, "wt")
	if (fp) { fprintf(fp, "%s^n", bits); fclose(fp); }
}

apply_always()
{
	if (g_event != EV_MOON) server_cmd("sv_gravity %d", p_on[P_MOON] ? 250 : 800)
}

/* ---------------- menu ---------------- */

public cmd_menu(id)
{
	new menu = menu_create("\yMegaMod Plus", "menu_h")
	new item[96], info[4]
	for (new f = 0; f < PFeat; f++)
	{
		formatex(item, charsmax(item), "%s %s", PName[f], p_on[f] ? "\y[ON]" : "\r[OFF]")
		num_to_str(f, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_additem(menu, "\yLigar todos", "a1")
	menu_additem(menu, "\rDesligar todos", "a0")
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

public menu_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	if (info[0] == 'a') { for (new f = 0; f < PFeat; f++) p_on[f] = (info[1] == '1'); }
	else { new f = str_to_num(info); p_on[f] = p_on[f] ? false : true; }
	save_cfg()
	apply_always()
	cmd_menu_page(id, item / 7)
	return PLUGIN_HANDLED
}

cmd_menu_page(id, page)
{
	cmd_menu(id)
	if (page > 0)
	{
		new m, nm, pg
		player_menu_info(id, m, nm, pg)
		if (nm != -1) menu_display(id, nm, page)
	}
}

/* ---------------- missoes diarias ---------------- */

today() { new s[16]; get_time("%Y%m%d", s, charsmax(s)); return str_to_num(s); }

load_missions()
{
	new day = today()
	new fp = fopen(g_misFile, "rt")
	if (fp)
	{
		new line[128], p[8][12]
		fgets(fp, line, charsmax(line)); fclose(fp)
		parse(line, p[0], 11, p[1], 11, p[2], 11, p[3], 11, p[4], 11, p[5], 11, p[6], 11)
		if (str_to_num(p[0]) == day)
		{
			g_misDay = day
			for (new i = 0; i < 3; i++) { g_mis[i] = clamp(str_to_num(p[1 + i]), 0, sizeof MISSIONS - 1); g_misProg[i] = str_to_num(p[4 + i]); g_misDone[i] = g_misProg[i] >= MISSIONS[g_mis[i]][m_goal]; }
			return
		}
	}
	// dia novo: sorteia 3 missoes diferentes usando a data como semente
	g_misDay = day
	new seed = day
	for (new i = 0; i < 3; i++)
	{
		new pick, ok
		do
		{
			seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
			pick = seed % sizeof MISSIONS
			ok = 1
			for (new j = 0; j < i; j++) if (g_mis[j] == pick || MISSIONS[g_mis[j]][m_type] == MISSIONS[pick][m_type]) ok = 0
		}
		while (!ok)
		g_mis[i] = pick; g_misProg[i] = 0; g_misDone[i] = false
	}
	save_missions()
}

save_missions()
{
	new fp = fopen(g_misFile, "wt")
	if (!fp) return
	fprintf(fp, "%d %d %d %d %d %d %d^n", g_misDay, g_mis[0], g_mis[1], g_mis[2], g_misProg[0], g_misProg[1], g_misProg[2])
	fclose(fp)
}

mission_add(id, type, wpn, amount)
{
	if (!p_on[P_MISSIONS] || is_user_bot(id)) return
	if (today() != g_misDay) load_missions()
	for (new i = 0; i < 3; i++)
	{
		if (g_misDone[i]) continue
		new m = g_mis[i]
		if (MISSIONS[m][m_type] != type) continue
		if ((type == MT_WEAPON || type == MT_MULTI) && MISSIONS[m][m_wpn] != wpn) continue
		g_misProg[i] += amount
		if (g_misProg[i] >= MISSIONS[m][m_goal])
		{
			g_misProg[i] = MISSIONS[m][m_goal]
			g_misDone[i] = true
			set_dhudmessage(255, 215, 0, -1.0, 0.2, 0, 0.0, 4.0)
			show_dhudmessage(id, "MISSAO CUMPRIDA!^n%s^n+150 XP  +5 pontos", MISSIONS[m][m_desc])
			server_cmd("mm_addxp 150 %d", id)
			server_cmd("mm_addpoints %d 5", id)
			client_cmd(id, "spk ^"vox/(p110) accomplished^"")
		}
	}
	save_missions()
}

public cmd_missions(id)
{
	if (today() != g_misDay) load_missions()
	client_print_color(id, print_team_default, "^4[Missoes de hoje]^1 %s", p_on[P_MISSIONS] ? "(+150 XP cada)" : "(desligadas no /plus)")
	for (new i = 0; i < 3; i++)
	{
		new m = g_mis[i]
		client_print_color(id, print_team_default, "^4%s^1 %s: ^3%d/%d", g_misDone[i] ? "[OK]" : "[  ]", MISSIONS[m][m_desc], g_misProg[i], MISSIONS[m][m_goal])
	}
	return PLUGIN_HANDLED
}

/* ---------------- mortes e dano ---------------- */

public ev_death()
{
	new k = read_data(1), v = read_data(2), hs = read_data(3)
	if (v >= 1 && v <= 32) g_sDeaths[v]++
	if (k < 1 || k > 32 || k == v || !is_user_connected(k)) return
	g_sKills[k]++
	g_roundKills[k]++
	if (hs) g_sHs[k]++
	new w = get_user_weapon(k)
	if (w > 0 && w < 32) g_wpnKills[k][w]++

	mission_add(k, MT_KILLS, 0, 1)
	if (hs) mission_add(k, MT_HS, 0, 1)
	if (w == CSW_KNIFE) mission_add(k, MT_KNIFE, 0, 1)
	mission_add(k, MT_WEAPON, w, 1)
	if (g_roundKills[k] == 3) mission_add(k, MT_MULTI, 3, 1)     // missao "3 numa rodada (3x)"
	if (g_roundKills[k] == 5) mission_add(k, MT_MULTI, 5, 1)     // missao "5 numa rodada"

	if ((p_on[P_VAMPIRE] || g_event == EV_VAMP) && is_user_alive(k))
		set_user_health(k, min(get_user_health(k) + 30, 200))

	if (p_on[P_HEADSHOTFX] && hs) head_burst(v)
}

head_burst(v)
{
	new o[3]; get_user_origin(v, o)
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BLOODSTREAM)
	write_coord(o[0]); write_coord(o[1]); write_coord(o[2] + 30)
	write_coord(random_num(-20, 20)); write_coord(random_num(-20, 20)); write_coord(60)
	write_byte(70); write_byte(160)
	message_end()
	for (new i = 0; i < 3; i++)
	{
		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_BLOODSPRITE)
		write_coord(o[0] + random_num(-10, 10)); write_coord(o[1] + random_num(-10, 10)); write_coord(o[2] + 28)
		write_short(g_sprBlood); write_short(g_sprBlood)
		write_byte(70); write_byte(14)
		message_end()
	}
}

public fw_DmgPre(victim, inflictor, attacker, Float:dmg, bits)
{
	g_hpPre[victim] = get_user_health(victim)
	if (attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker)) return HAM_IGNORED
	if (p_on[P_ONESHOT] || g_event == EV_ONESHOT)
	{
		if (cs_get_user_team(attacker) != cs_get_user_team(victim)) { SetHamParamFloat(4, 999.0); return HAM_HANDLED; }
	}
	return HAM_IGNORED
}

public fw_DmgPost(victim, inflictor, attacker, Float:dmg, bits)
{
	if (attacker < 1 || attacker > 32 || attacker == victim) return
	new d = g_hpPre[victim] - (is_user_alive(victim) ? get_user_health(victim) : 0)
	if (d > 0) g_sDmg[attacker] += d
}

public fw_Killed(victim, attacker, gib)
{
	if (victim == g_boss)
	{
		g_boss = 0
		set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 4.0)
		if (attacker >= 1 && attacker <= 32 && is_user_connected(attacker) && !is_user_bot(attacker))
		{
			new n[32]; get_user_name(attacker, n, charsmax(n))
			show_dhudmessage(0, "%s DERROTOU O CHEFAO!^n+300 XP  +10 pontos", n)
			server_cmd("mm_addxp 300 %d", attacker)
			server_cmd("mm_addpoints %d 10", attacker)
		}
		else show_dhudmessage(0, "O CHEFAO CAIU!")
	}
}

/* ---------------- rodadas ---------------- */

public ev_newround()
{
	g_round++
	arrayset(g_roundKills, 0, 33)
	end_event()
}

public ev_roundstart()
{
	// ondas de zumbis e modos novos tem chefes e regras proprias
	if (p_on[P_BOSS] && g_round % 4 == 0 && get_cvar_num("mm_mode") != 8 && get_cvar_num("mm_mode") < 14) set_task(1.0, "make_boss")
	if (p_on[P_EVENTS] && get_cvar_num("mm_mode") == 0) start_event()
	if (p_on[P_REPLAY])
	{
		new pl[32], n; get_players(pl, n, "ch")
		for (new i = 0; i < n; i++) client_cmd(pl[i], "stop; record mm_ultima_rodada")
	}
	// arma especial escolhida volta a cada rodada
	for (new id = 1; id <= 32; id++) if (g_special[id] && is_user_alive(id)) set_task(0.3, "give_special", id)
}

public ev_roundend()
{
	if (p_on[P_REPLAY]) set_task(2.5, "stop_record")
}

public stop_record()
{
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) client_cmd(pl[i], "stop")
}

human_team()
{
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++)
	{
		new CsTeams:t = cs_get_user_team(pl[i])
		if (t == CS_TEAM_T) return 1
		if (t == CS_TEAM_CT) return 2
	}
	return 0
}

public ev_ctwin() { round_result(human_team() == 2); }
public ev_twin()  { round_result(human_team() == 1); }

round_result(bool:humanWon)
{
	if (humanWon)
	{
		g_humWin++; g_humLose = 0
		new pl[32], n; get_players(pl, n, "ch")
		for (new i = 0; i < n; i++) mission_add(pl[i], MT_WINS, 0, 1)
	}
	else { g_humLose++; g_humWin = 0; }

	if (!p_on[P_ADAPTIVE]) return
	new d = get_cvar_num("bot_difficulty")
	static const dn[][] = { "Facil", "Normal", "Dificil", "Expert" }
	if (g_humWin >= 3 && d < 3)
	{
		g_humWin = 0
		set_task(3.0, "set_difficulty", d + 1)
		client_print_color(0, print_team_default, "^4[Plus]^1 Voce esta ganhando facil: bots sobem para ^3%s", dn[d + 1])
	}
	else if (g_humLose >= 3 && d > 0)
	{
		g_humLose = 0
		set_task(3.0, "set_difficulty", d - 1)
		client_print_color(0, print_team_default, "^4[Plus]^1 Bots pegando leve: dificuldade cai para ^3%s", dn[d - 1])
	}
}

public set_difficulty(d)
{
	server_cmd("mm_setdiff %d", d)   // o plugin principal aplica e salva
}

/* ---------------- chefao ---------------- */

public make_boss()
{
	new pl[32], n; get_players(pl, n, "ad")
	if (!n) return
	g_boss = pl[random(n)]
	new lvl = max(1, get_cvar_num("mm_level"))
	g_bossMaxHp = 2000 + 150 * lvl
	set_user_health(g_boss, g_bossMaxHp)
	cs_set_user_armor(g_boss, 200, CS_ARMOR_VESTHELM)
	set_user_rendering(g_boss, kRenderFxGlowShell, 160, 0, 255, kRenderNormal, 30)
	new mode = get_cvar_num("mm_mode")
	if (mode == 0 || mode == 3 || mode == 7) give_item(g_boss, "weapon_m249"), cs_set_user_bpammo(g_boss, CSW_M249, 200)
	new nm[32]; get_user_name(g_boss, nm, charsmax(nm))
	set_dhudmessage(160, 0, 255, -1.0, 0.22, 0, 0.0, 4.0)
	show_dhudmessage(0, "CHEFAO: %s^n%d de vida", nm, g_bossMaxHp)
	client_cmd(0, "spk ^"vox/(p80) warning _comma danger^"")
}

/* ---------------- eventos malucos ---------------- */

start_event()
{
	g_event = random(EV_COUNT)
	set_dhudmessage(255, 100, 255, -1.0, 0.15, 0, 0.0, 4.0)
	show_dhudmessage(0, "EVENTO DA RODADA:^n%s", EvName[g_event])
	switch (g_event)
	{
		case EV_MOON: server_cmd("sv_gravity 250")
		case EV_DARK: engfunc(EngFunc_LightStyle, 0, "b")
		case EV_PISTOL, EV_HP, EV_SPEED: {
			new pl[32], n; get_players(pl, n, "a")
			for (new i = 0; i < n; i++)
			{
				new id = pl[i]
				if (g_event == EV_PISTOL) { strip_user_weapons(id); give_item(id, "weapon_knife"); give_item(id, "weapon_deagle"); cs_set_user_bpammo(id, CSW_DEAGLE, 70); }
				else if (g_event == EV_HP) set_user_health(id, 500)
				else ExecuteHamB(Ham_CS_Player_ResetMaxSpeed, id)
			}
		}
	}
}

end_event()
{
	if (g_event == EV_MOON) server_cmd("sv_gravity %d", p_on[P_MOON] ? 250 : 800)
	if (g_event == EV_DARK) engfunc(EngFunc_LightStyle, 0, "m")
	g_event = -1
}

public fw_Speed(id)
{
	if (g_event == EV_SPEED && is_user_alive(id))
	{
		new Float:s = get_user_maxspeed(id)
		if (s > 1.0) set_user_maxspeed(id, s * 1.5)
	}
}

public fw_Spawn(id)
{
	if (is_user_alive(id) && g_special[id]) set_task(0.3, "give_special", id)
	if (id == g_boss) g_boss = 0
}

/* ---------------- armas especiais ---------------- */

public cmd_special(id)
{
	if (!p_on[P_SPECIAL]) { client_print_color(id, print_team_default, "^4[Plus]^1 Armas especiais desligadas (/plus)."); return PLUGIN_HANDLED; }
	new menu = menu_create("\yArmas especiais^n\dVoce recebe a arma em todo renascer", "special_h")
	new info[4]
	for (new s = 1; s < SP_COUNT; s++) { num_to_str(s, info, charsmax(info)); menu_additem(menu, SpName[s], info); }
	menu_additem(menu, "\rNenhuma", "0")
	menu_setprop(menu, MPROP_PERPAGE, 0)
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE) // sem paginacao o Sair so aparece forcado
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

public special_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	g_special[id] = str_to_num(info)
	if (g_special[id]) { give_special(id); client_print_color(id, print_team_default, "^4[Plus]^1 Arma especial: ^3%s", SpName[g_special[id]]); }
	return PLUGIN_HANDLED
}

public give_special(id)
{
	if (!is_user_alive(id) || !g_special[id] || !p_on[P_SPECIAL]) return
	give_item(id, SpWeapon[g_special[id]])
	cs_set_user_bpammo(id, SpCsw[g_special[id]], 100)
	engclient_cmd(id, SpWeapon[g_special[id]])
	ready_to_shoot(id)
}

public fw_Shoot(ent)
{
	if (!p_on[P_SPECIAL]) return
	new id = get_pdata_cbase(ent, 41, 4)
	if (id < 1 || id > 32 || !is_user_alive(id) || !g_special[id] || !shot_fired(ent, id)) return
	new csw = cs_get_weapon_id(ent)
	if (csw != SpCsw[g_special[id]]) return

	new Float:eye[3], Float:ofs[3], Float:ang[3], Float:fwd[3]
	pev(id, pev_origin, eye); pev(id, pev_view_ofs, ofs)
	for (new i = 0; i < 3; i++) eye[i] += ofs[i]
	pev(id, pev_v_angle, ang)
	engfunc(EngFunc_MakeVectors, ang)
	global_get(glb_v_forward, fwd)

	switch (g_special[id])
	{
		case SP_LAUNCHER: launch(id, eye, fwd, "models/grenade.mdl", 900.0, MOVETYPE_BOUNCE, 130.0, 280.0)
		case SP_CROSSBOW: launch(id, eye, fwd, "models/rpgrocket.mdl", 1800.0, MOVETYPE_FLY, 100.0, 180.0)
		case SP_RAY: {
			new Float:end[3]
			for (new i = 0; i < 3; i++) end[i] = eye[i] + fwd[i] * 8192.0
			new tr = create_tr2()
			engfunc(EngFunc_TraceLine, eye, end, DONT_IGNORE_MONSTERS, id, tr)
			get_tr2(tr, TR_vecEndPos, end)
			new hit = get_tr2(tr, TR_pHit)
			free_tr2(tr)
			message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
			write_byte(TE_BEAMPOINTS)
			engfunc(EngFunc_WriteCoord, eye[0]); engfunc(EngFunc_WriteCoord, eye[1]); engfunc(EngFunc_WriteCoord, eye[2] - 6.0)
			engfunc(EngFunc_WriteCoord, end[0]); engfunc(EngFunc_WriteCoord, end[1]); engfunc(EngFunc_WriteCoord, end[2])
			write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(5); write_byte(30); write_byte(20)
			write_byte(80); write_byte(220); write_byte(255); write_byte(255); write_byte(0)
			message_end()
			if (hit >= 1 && hit <= 32 && is_user_alive(hit) && cs_get_user_team(hit) != cs_get_user_team(id))
				ExecuteHamB(Ham_TakeDamage, hit, id, id, 150.0, DMG_SHOCK)
		}
	}
}

launch(id, const Float:from[3], const Float:dir[3], const model[], Float:speed, movetype, Float:dmg, Float:radius)
{
	new ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "info_target"))
	if (!pev_valid(ent)) return
	set_pev(ent, pev_classname, "mm_proj")
	engfunc(EngFunc_SetModel, ent, model)
	new Float:mins[3] = {-2.0, -2.0, -2.0}, Float:maxs[3] = {2.0, 2.0, 2.0}
	engfunc(EngFunc_SetSize, ent, mins, maxs)
	new Float:o[3], Float:v[3], Float:a[3]
	for (new i = 0; i < 3; i++) { o[i] = from[i] + dir[i] * 20.0; v[i] = dir[i] * speed; }
	engfunc(EngFunc_SetOrigin, ent, o)
	set_pev(ent, pev_velocity, v)
	engfunc(EngFunc_VecToAngles, v, a)
	set_pev(ent, pev_angles, a)
	set_pev(ent, pev_movetype, movetype)
	set_pev(ent, pev_solid, SOLID_BBOX)
	set_pev(ent, pev_owner, id)
	set_pev(ent, pev_dmg, dmg)
	set_pev(ent, pev_fuser1, radius)
	set_pev(ent, pev_gravity, movetype == MOVETYPE_FLY ? 0.0 : 0.6)
	// granada explode sozinha depois de 2 s se nao bater em ninguem
	set_pev(ent, pev_nextthink, get_gametime() + 2.0)
	set_task(2.0, "proj_timeout", ent)
}

public proj_timeout(ent) { if (pev_valid(ent)) explode(ent); }

public fw_Touch(ent, other)
{
	if (!pev_valid(ent)) return FMRES_IGNORED
	static cls[16]; pev(ent, pev_classname, cls, charsmax(cls))
	if (!equal(cls, "mm_proj")) return FMRES_IGNORED
	if (other == pev(ent, pev_owner)) return FMRES_IGNORED
	// lanca-granadas quica no chao; explode ao tocar jogador ou quando for flecha
	if (pev(ent, pev_movetype) == MOVETYPE_BOUNCE && !(other >= 1 && other <= 32)) return FMRES_IGNORED
	remove_task(ent)
	explode(ent)
	return FMRES_IGNORED
}

explode(ent)
{
	new Float:o[3]; pev(ent, pev_origin, o)
	new owner = pev(ent, pev_owner)
	new Float:dmg; pev(ent, pev_dmg, dmg)
	new Float:radius; pev(ent, pev_fuser1, radius)
	engfunc(EngFunc_RemoveEntity, ent)

	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_EXPLOSION)
	engfunc(EngFunc_WriteCoord, o[0]); engfunc(EngFunc_WriteCoord, o[1]); engfunc(EngFunc_WriteCoord, o[2] + 10.0)
	write_short(g_sprExplo); write_byte(25); write_byte(15); write_byte(0)
	message_end()

	if (owner < 1 || owner > 32 || !is_user_connected(owner)) return
	new CsTeams:team = cs_get_user_team(owner)
	for (new p = 1; p <= 32; p++)
	{
		if (!is_user_alive(p) || (p != owner && cs_get_user_team(p) == team)) continue
		new Float:po[3]; pev(p, pev_origin, po)
		new Float:dist = get_distance_f(o, po)
		if (dist > radius) continue
		new Float:d = dmg * (1.0 - dist / radius)
		if (p == owner) d *= 0.3
		if (d >= 1.0) ExecuteHamB(Ham_TakeDamage, p, owner, owner, d, DMG_BLAST)
	}
}

/* ---------------- placar ---------------- */

public ev_intermission()
{
	if (!p_on[P_SCORE]) return
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) show_score(pl[i])
}

public cmd_score(id) { show_score(id); return PLUGIN_HANDLED; }

show_score(id)
{
	new pl[32], n; get_players(pl, n)
	// ordena por kills (depois dano)
	for (new i = 0; i < n; i++) for (new j = i + 1; j < n; j++)
		if (g_sKills[pl[j]] > g_sKills[pl[i]] || (g_sKills[pl[j]] == g_sKills[pl[i]] && g_sDmg[pl[j]] > g_sDmg[pl[i]]))
		{ new t = pl[i]; pl[i] = pl[j]; pl[j] = t; }

	static motd[2048]
	new len = formatex(motd, charsmax(motd), "<body style=^"background:#111;color:#ddd;font-family:Arial^"><h2 style=^"color:#fc0^">Placar da partida</h2>")
	if (n)
	{
		new mvp[32]; get_user_name(pl[0], mvp, charsmax(mvp))
		len += formatex(motd[len], charsmax(motd) - len, "<h3>MVP: %s</h3>", mvp)
	}
	len += formatex(motd[len], charsmax(motd) - len, "<table width=100%% cellpadding=3><tr style=^"color:#fc0^"><td>Jogador</td><td>Kills</td><td>Mortes</td><td>HS</td><td>Dano</td></tr>")
	for (new i = 0; i < n && i < 16; i++)
	{
		new nm[32]; get_user_name(pl[i], nm, charsmax(nm))
		len += formatex(motd[len], charsmax(motd) - len, "<tr%s><td>%s</td><td>%d</td><td>%d</td><td>%d</td><td>%d</td></tr>",
			pl[i] == id ? " style=^"color:#7f7^"" : "", nm, g_sKills[pl[i]], g_sDeaths[pl[i]], g_sHs[pl[i]], g_sDmg[pl[i]])
	}
	len += formatex(motd[len], charsmax(motd) - len, "</table>")
	// melhor arma do jogador
	new best, bk
	for (new w = 1; w < 32; w++) if (g_wpnKills[id][w] > bk) { bk = g_wpnKills[id][w]; best = w; }
	if (best)
	{
		new wn[32]; get_weaponname(best, wn, charsmax(wn)); replace(wn, charsmax(wn), "weapon_", "")
		len += formatex(motd[len], charsmax(motd) - len, "<p>Sua melhor arma: <b>%s</b> (%d kills)</p>", wn, bk)
	}
	formatex(motd[len], charsmax(motd) - len, "</body>")
	show_motd(id, motd, "Placar")
}

/* ---------------- replay ---------------- */

public cmd_replay(id)
{
	client_print_color(id, print_team_default, "^4[Plus]^1 Para assistir: abra o console (~) e digite ^3playdemo mm_ultima_rodada^1 (encerra a partida atual).")
	if (!p_on[P_REPLAY]) client_print_color(id, print_team_default, "^4[Plus]^1 A gravacao esta desligada: ligue em /plus.")
	return PLUGIN_HANDLED
}

/* ---------------- HUD do chefao ---------------- */

public tick()
{
	if (!g_boss || !is_user_alive(g_boss)) return
	new hp = get_user_health(g_boss)
	new bar[32], filled = clamp(hp * 20 / max(g_bossMaxHp, 1), 0, 20)
	for (new i = 0; i < 20; i++) bar[i] = i < filled ? '|' : '.'
	bar[20] = 0
	new nm[32]; get_user_name(g_boss, nm, charsmax(nm))
	set_hudmessage(200, 80, 255, -1.0, 0.04, 0, 0.0, 0.6, 0.0, 0.0, 4)
	show_hudmessage(0, "CHEFAO %s  [%s]  %d HP", nm, bar, hp)
}

public client_putinserver(id)
{
	g_special[id] = 0
	g_sKills[id] = g_sDeaths[id] = g_sHs[id] = g_sDmg[id] = g_roundKills[id] = 0
	arrayset(g_wpnKills[id], 0, 32)
}
