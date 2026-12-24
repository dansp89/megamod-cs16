/* MegaMod Arena - modos de objetivo (dominacao, rei da colina, pega-bandeira, duelos,
   jailbreak, torneio), bots com personalidade/radio/clas, progresso (prestigio, patentes,
   historico, desafio semanal) e efeitos (kill cam, camera lenta, clutch/MVP).
   Abrir: /arena no chat. Tudo com liga/desliga. */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>

native mm_get_level(id) // megamod.sma

enum _:AFeat { A_DOM, A_KOTH, A_CTF, A_DUEL, A_JAIL, A_TOURN, A_RANDMAP, A_PERSON, A_RADIO, A_CLAN,
	A_PRESTIGE, A_PATENTE, A_HIST, A_WEEKLY, A_KILLCAM, A_SLOWMO, A_CLUTCH }
new const AName[AFeat][] = {
	"Dominacao: 3 pontos de captura", "Rei da colina: 1 ponto no meio", "Pega-bandeira (CTF)",
	"Fila de duelos 1x1 (um bot por vez)", "Jailbreak simples (TR presos, CT guardas)", "Torneio melhor de 3 mapas",
	"Mapa aleatorio no fim da partida", "Bots com personalidade", "Bots falam no radio e respondem",
	"Bots com tag de cla e rivalidade", "Prestigio (/prestigio no nivel 50)", "Patentes (Prata ate Global)",
	"Historico de partidas (/historico)", "Desafio semanal (/semanal)", "Kill cam (ver quem te matou)",
	"Camera lenta na ultima kill da rodada", "Anuncio de clutch e MVP da rodada"
}
new const bool:ADefault[AFeat] = { false, false, false, false, false, false, false, true, true, true, true, true, true, true, true, true, true }
new bool:a_on[AFeat], a_cfg[128], a_dir[128]

new g_sprRing
new g_roundKills[33], g_mapKills[33], g_mapDeaths[33], g_mapHs[33]


/* ---------------- progresso salvo ---------------- */
new g_prestige, g_mmr = 1000, g_week, g_weekType, g_weekProg, bool:g_weekDone
new g_rivalWins[2]          // vitorias de partidas: [0] cla TR, [1] cla CT
new g_series[2], g_seriesMap   // torneio: mapas vencidos por TR/CT e numero do mapa
new g_roundsWon[2]

new const Patente[][] = { "Prata I", "Prata II", "Prata III", "Prata IV", "Prata Elite", "Prata Elite Mestre",
	"Ouro I", "Ouro II", "Ouro III", "Ouro Mestre", "Mestre Guardiao I", "Mestre Guardiao II",
	"Mestre Guardiao Elite", "Distinto Mestre Guardiao", "Aguia Lendaria", "Aguia Lendaria Mestre",
	"Supremo Mestre de Primeira Classe", "Global Elite" }

enum { WK_KILLS, WK_HS, WK_WINS, WK_KNIFE, WK_COUNT }
new const WeekDesc[WK_COUNT][] = { "Mate 300 inimigos", "Faca 80 headshots", "Venca 40 rodadas", "Mate 25 na faca" }
new const WeekGoal[WK_COUNT] = { 300, 80, 40, 25 }

/* ---------------- objetivos ---------------- */
#define MAXPTS 3
new Float:g_pt[MAXPTS][3], g_ptCount, g_ptOwner[MAXPTS], g_score[2]
#define DOM_WIN 200
new Float:g_flagBase[2][3], g_flagCarrier[2], g_flagEnt[2], g_caps[2]
new g_duelStreak, g_duelBest
new g_jailDay, g_clutchVs
new const RadioCmds[][] = { "coverme", "takepoint", "holdpos", "regroup", "followme", "takingfire", "go", "fallback", "sticktog", "getinpos", "stormfront", "report", "roger", "enemyspot", "needbackup", "sectorclear", "inposition", "reportingin", "getout", "negative", "enemydown" }
new const JailDay[][] = { "Dia normal: TRs so com faca", "Dia livre: TRs ganham pistola", "Dia de esconde: TRs invisiveis por 20 s", "Dia de guerra: todos armados" }

/* ---------------- bots ---------------- */
enum { PS_NONE, PS_SNIPER, PS_RUSHER, PS_SHOTGUN, PS_TANK, PS_COUNT }
new g_person[33]
new const ClanTag[2][] = { "[LOBO]", "[URSO]" }
new const RadioLine[][] = { "Me cubra!", "Inimigo avistado!", "Preciso de reforco!", "Vamos, vamos, vamos!", "Segurando esta posicao.", "Setor limpo.", "Estou indo!", "Cuidado, sniper!" }
new const RadioReply[][] = { "Entendido!", "Afirmativo, estou indo.", "Pode deixar.", "Ok, cobrindo voce!", "Negativo, estou ocupado!" }

public plugin_precache()
{
	g_sprRing = precache_model("sprites/shockwave.spr")
	precache_model("models/w_backpack.mdl")
}

public plugin_init()
{
	register_plugin("MegaMod Arena", "1.0", "local")
	register_clcmd("say /arena", "cmd_menu"); register_clcmd("mm_arena", "cmd_menu")
	register_clcmd("megamod_arena", "cmd_menu")
	register_clcmd("say /prestigio", "cmd_prestige"); register_clcmd("mm_prestigio", "cmd_prestige")
	register_clcmd("say /patente", "cmd_patente"); register_clcmd("mm_patente", "cmd_patente")
	register_clcmd("say /historico", "cmd_hist"); register_clcmd("mm_historico", "cmd_hist")
	register_clcmd("say /semanal", "cmd_week"); register_clcmd("mm_semanal", "cmd_week")
	register_clcmd("say /torneio", "cmd_tourn"); register_clcmd("mm_torneio", "cmd_tourn")
	for (new i = 0; i < sizeof RadioCmds; i++) register_clcmd(RadioCmds[i], "cmd_radio")

	RegisterHam(Ham_Spawn, "player", "fw_Spawn", 1)
	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	register_forward(FM_Touch, "fw_Touch")
	register_event("DeathMsg", "ev_death", "a")
	register_event("HLTV", "ev_newround", "a", "1=0", "2=0")
	register_event("30", "ev_intermission", "a")
	register_logevent("ev_roundstart", 2, "1=Round_Start")
	register_logevent("ev_ctwin", 6, "3=CTs_Win")
	register_logevent("ev_twin", 6, "3=Terrorists_Win")
	register_srvcmd("mm_save_all", "srv_save_all")
	register_srvcmd("mm_reload_all", "srv_reload_all")
	set_task(1.0, "tick", _, _, _, "b")
	set_task(25.0, "bot_radio", _, _, _, "b")
}


public plugin_cfg()
{
	get_configsdir(a_dir, charsmax(a_dir))
	formatex(a_cfg, charsmax(a_cfg), "%s/megamod_arena_save.txt", a_dir)
	load_cfg()
	load_prog()
	find_points()
	if (a_on[A_DUEL]) server_cmd("bot_quota 1")
}

load_cfg()
{
	for (new f = 0; f < AFeat; f++) a_on[f] = ADefault[f]
	new fp = fopen(a_cfg, "rt")
	if (fp)
	{
		new bits[64]; fgets(fp, bits, charsmax(bits)); fclose(fp); trim(bits)
		for (new f = 0; f < AFeat && bits[f]; f++) a_on[f] = (bits[f] == '1')
	}
}

public srv_save_all() { save_cfg(); save_prog(); return PLUGIN_CONTINUE; }
public srv_reload_all() { load_cfg(); load_prog(); return PLUGIN_CONTINUE; }

save_cfg()
{
	new bits[64]
	for (new f = 0; f < AFeat; f++) bits[f] = a_on[f] ? '1' : '0'
	bits[AFeat] = 0
	new fp = fopen(a_cfg, "wt")
	if (fp) { fprintf(fp, "%s^n", bits); fclose(fp); }
}

/* formato: prestigio mmr semana tipo progresso feito rivalTR rivalCT serieTR serieCT mapaSerie duelRecorde */
load_prog()
{
	new f[160]; formatex(f, charsmax(f), "%s/megamod_arena_progresso.txt", a_dir)
	new fp = fopen(f, "rt")
	if (fp)
	{
		new line[160], p[12][12]
		fgets(fp, line, charsmax(line)); fclose(fp)
		parse(line, p[0], 11, p[1], 11, p[2], 11, p[3], 11, p[4], 11, p[5], 11, p[6], 11, p[7], 11, p[8], 11, p[9], 11, p[10], 11, p[11], 11)
		g_prestige = str_to_num(p[0]); g_mmr = p[1][0] ? str_to_num(p[1]) : 1000
		g_week = str_to_num(p[2]); g_weekType = clamp(str_to_num(p[3]), 0, WK_COUNT - 1)
		g_weekProg = str_to_num(p[4]); g_weekDone = str_to_num(p[5]) != 0
		g_rivalWins[0] = str_to_num(p[6]); g_rivalWins[1] = str_to_num(p[7])
		g_series[0] = str_to_num(p[8]); g_series[1] = str_to_num(p[9]); g_seriesMap = str_to_num(p[10])
		g_duelBest = str_to_num(p[11])
	}
	check_week()
}

save_prog()
{
	new f[160]; formatex(f, charsmax(f), "%s/megamod_arena_progresso.txt", a_dir)
	new fp = fopen(f, "wt")
	if (!fp) return
	fprintf(fp, "%d %d %d %d %d %d %d %d %d %d %d %d^n", g_prestige, g_mmr, g_week, g_weekType, g_weekProg, g_weekDone,
		g_rivalWins[0], g_rivalWins[1], g_series[0], g_series[1], g_seriesMap, g_duelBest)
	fclose(fp)
}

week_now() { return get_systime() / 604800; }

check_week()
{
	new w = week_now()
	if (w == g_week) return
	g_week = w; g_weekType = w % WK_COUNT; g_weekProg = 0; g_weekDone = false
	save_prog()
}

week_add(id, type, n)
{
	if (!a_on[A_WEEKLY] || is_user_bot(id) || g_weekDone) return
	check_week()
	if (g_weekType != type) return
	g_weekProg += n
	if (g_weekProg >= WeekGoal[type])
	{
		g_weekProg = WeekGoal[type]; g_weekDone = true
		set_dhudmessage(255, 215, 0, -1.0, 0.2, 0, 0.0, 5.0)
		show_dhudmessage(id, "DESAFIO SEMANAL CUMPRIDO!^n%s^n+1000 XP  +20 pontos", WeekDesc[type])
		server_cmd("mm_addxp 1000 %d", id); server_cmd("mm_addpoints %d 20", id)
	}
	save_prog()
}

/* ---------------- menu ---------------- */

public cmd_menu(id)
{
	new menu = menu_create("\yMegaMod Arena", "menu_h")
	new item[96], info[4]
	for (new f = 0; f < AFeat; f++)
	{
		formatex(item, charsmax(item), "%s %s", AName[f], a_on[f] ? "\y[ON]" : "\r[OFF]")
		num_to_str(f, info, charsmax(info))
		menu_additem(menu, item, info)
	}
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
	new f = str_to_num(info)
	a_on[f] = a_on[f] ? false : true
	// modos de objetivo sao exclusivos entre si
	if (a_on[f] && f <= A_JAIL) for (new o = A_DOM; o <= A_JAIL; o++) if (o != f) a_on[o] = false
	save_cfg()
	if (f == A_DUEL) server_cmd("bot_quota %d", a_on[A_DUEL] ? 1 : 9)
	if (f <= A_JAIL || f == A_TOURN) { g_score[0] = g_score[1] = 0; server_cmd("sv_restart 3"); }
	if (f == A_CLAN) rename_bots()
	client_print_color(id, print_team_default, "^4[Arena]^1 %s: %s", AName[f], a_on[f] ? "^4ON" : "^3OFF")
	cmd_menu(id)
	return PLUGIN_HANDLED
}

/* ---------------- pontos de captura / bandeiras ---------------- */

find_points()
{
	new Float:t[3], Float:c[3], nt, nc, ent = -1
	new Float:o[3]
	while ((ent = engfunc(EngFunc_FindEntityByString, ent, "classname", "info_player_deathmatch")) > 0)
	{ pev(ent, pev_origin, o); if (!nt) t = o; nt++; }
	ent = -1
	while ((ent = engfunc(EngFunc_FindEntityByString, ent, "classname", "info_player_start")) > 0)
	{ pev(ent, pev_origin, o); if (!nc) c = o; nc++; }
	if (!nt || !nc) { g_ptCount = 0; return; }
	g_flagBase[0] = t; g_flagBase[1] = c
	// 3 pontos: perto do TR, no meio, perto do CT
	for (new i = 0; i < 3; i++)
	{
		g_pt[0][i] = t[i] + (c[i] - t[i]) * 0.25
		g_pt[1][i] = (t[i] + c[i]) * 0.5
		g_pt[2][i] = t[i] + (c[i] - t[i]) * 0.75
	}
	// desce os pontos ate o chao
	for (new p = 0; p < 3; p++)
	{
		new Float:down[3]; down = g_pt[p]; down[2] -= 2048.0
		new tr = create_tr2()
		engfunc(EngFunc_TraceLine, g_pt[p], down, IGNORE_MONSTERS, 0, tr)
		new Float:fr; get_tr2(tr, TR_flFraction, fr)
		if (fr < 1.0) get_tr2(tr, TR_vecEndPos, g_pt[p])
		free_tr2(tr)
		g_pt[p][2] += 10.0
	}
	g_ptCount = 3
}

obj_mode()
{
	if (a_on[A_DOM]) return A_DOM
	if (a_on[A_KOTH]) return A_KOTH
	if (a_on[A_CTF]) return A_CTF
	return -1
}

ring(const Float:o[3], r, g, b)
{
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BEAMCYLINDER)
	engfunc(EngFunc_WriteCoord, o[0]); engfunc(EngFunc_WriteCoord, o[1]); engfunc(EngFunc_WriteCoord, o[2])
	engfunc(EngFunc_WriteCoord, o[0]); engfunc(EngFunc_WriteCoord, o[1]); engfunc(EngFunc_WriteCoord, o[2] + 200.0)
	write_short(g_sprRing); write_byte(0); write_byte(0); write_byte(10); write_byte(12); write_byte(0)
	write_byte(r); write_byte(g); write_byte(b); write_byte(180); write_byte(0)
	message_end()
}

public tick()
{
	new m = obj_mode()
	if ((m == A_DOM || m == A_KOTH) && g_ptCount)
	{
		new first = m == A_KOTH ? 1 : 0, last = m == A_KOTH ? 1 : 2
		for (new p = first; p <= last; p++)
		{
			new in[2]
			for (new id = 1; id <= 32; id++)
			{
				if (!is_user_alive(id)) continue
				new Float:o[3]; pev(id, pev_origin, o)
				if (get_distance_f(o, g_pt[p]) > 160.0) continue
				new CsTeams:t = cs_get_user_team(id)
				if (t == CS_TEAM_T) in[0]++; else if (t == CS_TEAM_CT) in[1]++
			}
			if (in[0] && !in[1] && g_ptOwner[p] != 1) { g_ptOwner[p] = 1; client_print(0, print_center, "Terroristas capturaram o ponto %c!", 'A' + p); }
			if (in[1] && !in[0] && g_ptOwner[p] != 2) { g_ptOwner[p] = 2; client_print(0, print_center, "CTs capturaram o ponto %c!", 'A' + p); }
			if (g_ptOwner[p]) g_score[g_ptOwner[p] - 1] += (m == A_KOTH ? 3 : 1)
			ring(g_pt[p], g_ptOwner[p] == 1 ? 255 : (g_ptOwner[p] == 2 ? 60 : 200), g_ptOwner[p] == 0 ? 200 : 60, g_ptOwner[p] == 2 ? 255 : (g_ptOwner[p] == 1 ? 60 : 200))
		}
		set_hudmessage(255, 255, 255, -1.0, 0.02, 0, 0.0, 1.1, 0.0, 0.0, 3)
		show_hudmessage(0, "%s   TR %d  x  %d CT   (meta %d)", m == A_KOTH ? "REI DA COLINA" : "DOMINACAO", g_score[0], g_score[1], DOM_WIN)
		for (new t = 0; t < 2; t++) if (g_score[t] >= DOM_WIN) obj_win(t)
	}
	else if (m == A_CTF && g_ptCount)
	{
		for (new t = 0; t < 2; t++)
		{
			if (!pev_valid(g_flagEnt[t])) make_flag(t)
			if (g_flagCarrier[t] && pev_valid(g_flagEnt[t]))
			{
				new Float:o[3]; pev(g_flagCarrier[t], pev_origin, o); o[2] += 40.0
				engfunc(EngFunc_SetOrigin, g_flagEnt[t], o)
			}
		}
		set_hudmessage(255, 255, 255, -1.0, 0.02, 0, 0.0, 1.1, 0.0, 0.0, 3)
		show_hudmessage(0, "PEGA-BANDEIRA   TR %d  x  %d CT   (3 capturas vence)", g_caps[0], g_caps[1])
	}
}

obj_win(t)
{
	set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 5.0)
	show_dhudmessage(0, "%s VENCERAM O OBJETIVO!", t == 0 ? "TERRORISTAS" : "CONTRA-TERRORISTAS")
	g_score[0] = g_score[1] = 0; g_caps[0] = g_caps[1] = 0
	arrayset(g_ptOwner, 0, MAXPTS)
	new hum = human_team()
	if (hum == t + 1) server_cmd("mm_addxp 200")
	// mata o time perdedor para encerrar a rodada
	for (new id = 1; id <= 32; id++)
		if (is_user_alive(id) && _:cs_get_user_team(id) == 2 - t) user_kill(id, 1)
}

make_flag(t)
{
	new ent = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "info_target"))
	if (!pev_valid(ent)) return
	set_pev(ent, pev_classname, "mm_flag")
	engfunc(EngFunc_SetModel, ent, "models/w_backpack.mdl")
	new Float:mins[3] = {-16.0, -16.0, 0.0}, Float:maxs[3] = {16.0, 16.0, 32.0}
	engfunc(EngFunc_SetSize, ent, mins, maxs)
	engfunc(EngFunc_SetOrigin, ent, g_flagBase[t])
	set_pev(ent, pev_solid, SOLID_TRIGGER)
	set_pev(ent, pev_movetype, MOVETYPE_NONE)
	set_pev(ent, pev_iuser1, t)
	set_pev(ent, pev_renderfx, kRenderFxGlowShell)
	new Float:col[3]; col[0] = t == 0 ? 255.0 : 0.0; col[2] = t == 1 ? 255.0 : 0.0
	set_pev(ent, pev_rendercolor, col)
	set_pev(ent, pev_renderamt, 30.0)
	g_flagEnt[t] = ent; g_flagCarrier[t] = 0
}

flag_home(t)
{
	g_flagCarrier[t] = 0
	if (pev_valid(g_flagEnt[t])) { engfunc(EngFunc_SetOrigin, g_flagEnt[t], g_flagBase[t]); set_pev(g_flagEnt[t], pev_solid, SOLID_TRIGGER); }
}

public fw_Touch(ent, id)
{
	if (!a_on[A_CTF] || id < 1 || id > 32 || !is_user_alive(id) || !pev_valid(ent)) return FMRES_IGNORED
	static cls[16]; pev(ent, pev_classname, cls, charsmax(cls))
	if (!equal(cls, "mm_flag")) return FMRES_IGNORED
	new t = pev(ent, pev_iuser1)
	new my = _:cs_get_user_team(id) - 1
	if (my < 0 || my > 1) return FMRES_IGNORED
	if (t != my && !g_flagCarrier[t])
	{
		g_flagCarrier[t] = id
		set_pev(ent, pev_solid, SOLID_NOT)
		new n[32]; get_user_name(id, n, charsmax(n))
		client_print(0, print_center, "%s pegou a bandeira inimiga!", n)
	}
	else if (t == my && g_flagCarrier[1 - my] == id)
	{
		// entregou a bandeira inimiga na propria base
		g_caps[my]++
		flag_home(1 - my)
		new n[32]; get_user_name(id, n, charsmax(n))
		client_print(0, print_center, "%s CAPTUROU A BANDEIRA! (%d/3)", n, g_caps[my])
		if (!is_user_bot(id)) server_cmd("mm_addxp 100 %d", id)
		if (g_caps[my] >= 3) obj_win(my)
	}
	return FMRES_IGNORED
}

/* ---------------- rodadas ---------------- */

human_team()
{
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) { new t = _:cs_get_user_team(pl[i]); if (t == 1 || t == 2) return t; }
	return 0
}

human_id()
{
	new pl[32], n; get_players(pl, n, "ch")
	return n ? pl[0] : 0
}

public ev_newround()
{
	arrayset(g_roundKills, 0, 33)
	server_cmd("host_framerate 0")
	for (new t = 0; t < 2; t++) flag_home(t)
}

public ev_roundstart()
{
	if (a_on[A_JAIL])
	{
		g_jailDay = random(sizeof JailDay)
		set_dhudmessage(255, 160, 0, -1.0, 0.18, 0, 0.0, 5.0)
		show_dhudmessage(0, "JAILBREAK^n%s", JailDay[g_jailDay])
		for (new id = 1; id <= 32; id++) if (is_user_alive(id)) set_task(0.5, "jail_equip", id)
	}
	if (a_on[A_DUEL])
	{
		set_dhudmessage(0, 200, 255, -1.0, 0.2, 0, 0.0, 3.0)
		show_dhudmessage(0, "DUELO %d  (recorde %d)", g_duelStreak + 1, g_duelBest)
	}
}

public jail_equip(id)
{
	if (!is_user_alive(id)) return
	new CsTeams:t = cs_get_user_team(id)
	if (t == CS_TEAM_T)
	{
		if (g_jailDay != 3) { strip_user_weapons(id); give_item(id, "weapon_knife"); }
		if (g_jailDay == 1) { give_item(id, "weapon_glock18"); cs_set_user_bpammo(id, CSW_GLOCK18, 40); }
		if (g_jailDay == 2) { set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, 10); set_task(20.0, "unhide", id); }
		set_user_health(id, 100)
	}
	else if (t == CS_TEAM_CT)
	{
		give_item(id, "weapon_m4a1"); cs_set_user_bpammo(id, CSW_M4A1, 90)
		give_item(id, "weapon_deagle"); cs_set_user_bpammo(id, CSW_DEAGLE, 35)
		set_user_health(id, 150)
	}
}

public unhide(id) { if (is_user_connected(id)) set_user_rendering(id); }

public ev_ctwin() { round_end(2); }
public ev_twin()  { round_end(1); }

round_end(win)
{
	g_roundsWon[win - 1]++
	new hum = human_team(), h = human_id()
	new bool:humWon = hum == win

	if (a_on[A_PATENTE] && hum)
	{
		new old = rank_of(g_mmr)
		g_mmr = clamp(g_mmr + (humWon ? 12 : -10), 0, 5000)
		new now = rank_of(g_mmr)
		if (now != old && h)
		{
			set_dhudmessage(now > old ? 0 : 255, now > old ? 255 : 80, 0, -1.0, 0.3, 0, 0.0, 4.0)
			show_dhudmessage(h, "%s DE PATENTE!^n%s", now > old ? "SUBIU" : "CAIU", Patente[now])
		}
	}
	if (humWon && h) week_add(h, WK_WINS, 1)

	if (a_on[A_DUEL] && hum)
	{
		if (humWon)
		{
			g_duelStreak++
			if (g_duelStreak > g_duelBest) g_duelBest = g_duelStreak
			server_cmd("mm_addxp %d %d", 10 + g_duelStreak * 5, h)
			server_cmd("bot_kick;bot_quota 1")   // proximo adversario
		}
		else
		{
			if (h) client_print_color(h, print_team_default, "^4[Duelo]^1 Fim da fila! Voce venceu ^3%d^1 duelos seguidos (recorde %d).", g_duelStreak, g_duelBest)
			g_duelStreak = 0
		}
	}

	// clutch: humano foi o ultimo vivo do time contra 2+ e venceu
	if (a_on[A_CLUTCH] && humWon && h && is_user_alive(h) && g_clutchVs >= 2)
	{
		set_dhudmessage(255, 215, 0, -1.0, 0.22, 0, 0.0, 4.0)
		show_dhudmessage(0, "CLUTCH 1 contra %d!", g_clutchVs)
		client_cmd(0, "spk ^"vox/(p90) unbelievable^"")
		server_cmd("mm_addxp 100 %d", h)
	}
	g_clutchVs = 0
	if (a_on[A_CLUTCH])
	{
		new best, bk
		for (new id = 1; id <= 32; id++) if (g_roundKills[id] > bk) { bk = g_roundKills[id]; best = id; }
		if (best && bk >= 2)
		{
			new n[32]; get_user_name(best, n, charsmax(n))
			client_print_color(0, print_team_default, "^4[MVP da rodada]^1 %s com ^3%d^1 kills", n, bk)
		}
	}
	save_prog()
}


rank_of(mmr) { return clamp((mmr - 600) / 60, 0, sizeof Patente - 1); }

/* ---------------- mortes ---------------- */

public ev_death()
{
	new k = read_data(1), v = read_data(2), hs = read_data(3)
	if (v >= 1 && v <= 32) g_mapDeaths[v]++
	if (k >= 1 && k <= 32 && k != v && is_user_connected(k))
	{
		g_roundKills[k]++; g_mapKills[k]++
		if (hs) g_mapHs[k]++
		week_add(k, WK_KILLS, 1)
		if (hs) week_add(k, WK_HS, 1)
		if (get_user_weapon(k) == CSW_KNIFE) week_add(k, WK_KNIFE, 1)
	}
	// CTF: quem carregava a bandeira morreu
	for (new t = 0; t < 2; t++) if (g_flagCarrier[t] == v) { flag_home(t); client_print(0, print_center, "A bandeira voltou para a base!"); }

	// clutch: ficou so o humano vivo no time?
	new h = human_id()
	if (h && is_user_alive(h) && !g_clutchVs)
	{
		new CsTeams:ht = cs_get_user_team(h), mates, foes
		for (new id = 1; id <= 32; id++)
		{
			if (!is_user_alive(id) || id == h) continue
			if (cs_get_user_team(id) == ht) mates++; else foes++
		}
		if (!mates && foes >= 2) { g_clutchVs = foes; client_print(h, print_center, "1 contra %d. E com voce!", foes); }
	}

	// camera lenta na ultima kill da rodada
	if (a_on[A_SLOWMO] && k >= 1 && k <= 32 && k != v)
	{
		new alive[2]
		for (new id = 1; id <= 32; id++) if (is_user_alive(id)) { new t = _:cs_get_user_team(id); if (t == 1 || t == 2) alive[t - 1]++; }
		if (!alive[0] || !alive[1])
		{
			server_cmd("host_framerate 0.004")
			set_task(0.5, "slowmo_off")
		}
	}
}

public slowmo_off() { server_cmd("host_framerate 0"); }

public fw_Killed(victim, killer, gib)
{
	if (!a_on[A_KILLCAM] || is_user_bot(victim) || killer < 1 || killer > 32 || killer == victim || !is_user_alive(killer)) return
	engfunc(EngFunc_SetView, victim, killer)
	message_begin(MSG_ONE, get_user_msgid("ScreenFade"), _, victim)
	write_short(1 << 10); write_short(1 << 11); write_short(0)
	write_byte(200); write_byte(0); write_byte(0); write_byte(70)
	message_end()
	new n[32]; get_user_name(killer, n, charsmax(n))
	client_print(victim, print_center, "Morto por %s (%d HP restante)", n, get_user_health(killer))
	set_task(2.5, "killcam_off", victim)
}

public killcam_off(id) { if (is_user_connected(id)) engfunc(EngFunc_SetView, id, id); }

/* ---------------- spawn: personalidade e cla ---------------- */

public fw_Spawn(id)
{
	if (!is_user_alive(id)) return
	if (is_user_bot(id))
	{
		if (a_on[A_PERSON] && get_cvar_num("mm_mode") == 0 && !a_on[A_JAIL])
		{
			if (!g_person[id]) g_person[id] = random_num(1, PS_COUNT - 1)
			set_task(0.6, "apply_person", id)
		}
		if (a_on[A_CLAN]) set_task(0.2, "clan_name", id)
	}
	if (a_on[A_JAIL]) set_task(0.5, "jail_equip", id)
}

public apply_person(id)
{
	if (!is_user_alive(id)) return
	switch (g_person[id])
	{
		case PS_SNIPER: { give_item(id, "weapon_awp"); cs_set_user_bpammo(id, CSW_AWP, 30); engclient_cmd(id, "weapon_awp"); }
		case PS_RUSHER: { set_user_maxspeed(id, 320.0); set_user_health(id, 120); engclient_cmd(id, "weapon_knife"); }
		case PS_SHOTGUN: { give_item(id, "weapon_xm1014"); cs_set_user_bpammo(id, CSW_XM1014, 32); engclient_cmd(id, "weapon_xm1014"); }
		case PS_TANK: { set_user_health(id, 200); cs_set_user_armor(id, 200, CS_ARMOR_VESTHELM); set_user_maxspeed(id, 210.0); }
	}
}

public clan_name(id)
{
	if (!is_user_connected(id) || !a_on[A_CLAN]) return
	new t = _:cs_get_user_team(id) - 1
	if (t < 0 || t > 1) return
	new n[32]; get_user_name(id, n, charsmax(n))
	if (containi(n, ClanTag[t]) == 0) return
	replace(n, charsmax(n), ClanTag[0], ""); replace(n, charsmax(n), ClanTag[1], ""); trim(n)
	new nn[40]; formatex(nn, charsmax(nn), "%s%s", ClanTag[t], n)
	set_user_info(id, "name", nn)
}

rename_bots() { for (new id = 1; id <= 32; id++) if (is_user_bot(id)) clan_name(id); }

public client_disconnected(id)
{
	g_person[id] = 0
	g_roundKills[id] = g_mapKills[id] = g_mapDeaths[id] = g_mapHs[id] = 0
}

/* ---------------- radio ---------------- */

public bot_radio()
{
	if (!a_on[A_RADIO]) return
	new pl[32], n; get_players(pl, n, "ad")
	if (!n) return
	new id = pl[random(n)]
	say_team_as(id, RadioLine[random(sizeof RadioLine)])
}

public cmd_radio(id)
{
	if (!a_on[A_RADIO] || is_user_bot(id)) return PLUGIN_CONTINUE
	set_task(random_float(0.8, 1.8), "radio_reply", id)
	return PLUGIN_CONTINUE
}

public radio_reply(id)
{
	if (!is_user_connected(id)) return
	new CsTeams:t = cs_get_user_team(id), mates[32], n
	for (new b = 1; b <= 32; b++) if (is_user_alive(b) && is_user_bot(b) && cs_get_user_team(b) == t) mates[n++] = b
	if (!n) return
	say_team_as(mates[random(n)], RadioReply[random(sizeof RadioReply)])
	client_cmd(id, "spk radio/roger")
}

say_team_as(bot, const msg[])
{
	new n[32]; get_user_name(bot, n, charsmax(n))
	new CsTeams:t = cs_get_user_team(bot)
	for (new id = 1; id <= 32; id++)
		if (is_user_connected(id) && !is_user_bot(id) && cs_get_user_team(id) == t)
			client_print_color(id, bot, "^1(RADIO) ^3%s^1: %s", n, msg)
}

/* ---------------- comandos de progresso ---------------- */

public cmd_prestige(id)
{
	if (!a_on[A_PRESTIGE]) { client_print_color(id, print_team_default, "^4[Arena]^1 Prestigio desligado (/arena)."); return PLUGIN_HANDLED; }
	if (id != 1 && !is_dedicated_server()) { client_print_color(id, print_team_default, "^4[Prestigio]^1 So o dono do jogo tem prestigio."); return PLUGIN_HANDLED; }
	if (mm_get_level(id) < 50)
	{
		client_print_color(id, print_team_default, "^4[Prestigio]^1 Chegue ao nivel 50 (agora: %d). Prestigio atual: ^3%d estrela(s)", mm_get_level(id), g_prestige)
		return PLUGIN_HANDLED
	}
	g_prestige++
	save_prog()
	server_cmd("mm_addxp -99999999 %d", id)
	set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 6.0)
	show_dhudmessage(0, "PRESTIGIO %d!^nNivel volta ao 1, voce ganhou mais uma estrela", g_prestige)
	return PLUGIN_HANDLED
}

public cmd_patente(id)
{
	new r = rank_of(g_mmr)
	client_print_color(id, print_team_default, "^4[Patente]^1 ^3%s^1 (%d pontos). Proxima: %s", Patente[r], g_mmr, r < sizeof Patente - 1 ? Patente[r + 1] : "-- topo --")
	client_print_color(id, print_team_default, "^4[Patente]^1 Vitoria +12, derrota -10. Prestigio: %d estrela(s)", g_prestige)
	return PLUGIN_HANDLED
}

public cmd_week(id)
{
	check_week()
	client_print_color(id, print_team_default, "^4[Desafio semanal]^1 %s: ^3%d/%d^1 %s (+1000 XP)", WeekDesc[g_weekType], g_weekProg, WeekGoal[g_weekType], g_weekDone ? "^4CUMPRIDO" : "")
	return PLUGIN_HANDLED
}

public cmd_tourn(id)
{
	client_print_color(id, print_team_default, "^4[Torneio]^1 Mapa %d de 3. Placar: TR %d x %d CT (primeiro a 2 mapas vence)", g_seriesMap + 1, g_series[0], g_series[1])
	return PLUGIN_HANDLED
}

/* ---------------- fim do mapa: historico, torneio, rivalidade, mapa aleatorio ---------------- */

public ev_intermission()
{
	new h = human_id()
	new winner = g_roundsWon[0] > g_roundsWon[1] ? 0 : (g_roundsWon[1] > g_roundsWon[0] ? 1 : -1)

	if (a_on[A_CLAN] && winner >= 0)
	{
		g_rivalWins[winner]++
		client_print_color(0, print_team_default, "^4[Rivalidade]^1 %s %d x %d %s", ClanTag[0], g_rivalWins[0], g_rivalWins[1], ClanTag[1])
	}

	if (a_on[A_TOURN] && winner >= 0)
	{
		g_series[winner]++; g_seriesMap++
		if (g_series[winner] >= 2)
		{
			set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 8.0)
			show_dhudmessage(0, "%s SAO CAMPEOES DO TORNEIO! (%d x %d)", winner == 0 ? "TERRORISTAS" : "CTs", g_series[0], g_series[1])
			if (human_team() == winner + 1) { server_cmd("mm_addxp 500"); client_cmd(0, "spk ^"vox/(p90) champion^""); }
			g_series[0] = g_series[1] = 0; g_seriesMap = 0
		}
		else client_print_color(0, print_team_default, "^4[Torneio]^1 Serie: TR %d x %d CT", g_series[0], g_series[1])
	}

	if (a_on[A_HIST] && h)
	{
		new f[160]; formatex(f, charsmax(f), "%s/megamod_historico.txt", a_dir)
		new fp = fopen(f, "at")
		if (fp)
		{
			new date[20], map[32]; get_time("%d/%m/%Y_%H:%M", date, charsmax(date)); get_mapname(map, charsmax(map))
			new hum = human_team()
			fprintf(fp, "%s %s %d %d %d %d^n", date, map, g_mapKills[h], g_mapDeaths[h], g_mapHs[h], hum && winner == hum - 1)
			fclose(fp)
		}
	}
	save_prog()

	if (a_on[A_RANDMAP]) set_task(6.0, "random_map")
}

public random_map()
{
	new maps[64][32], n, cur[32], file[64]
	get_mapname(cur, charsmax(cur))
	new dir = open_dir("maps", file, charsmax(file))
	if (!dir) return
	do
	{
		new l = strlen(file)
		if (l > 4 && equali(file[l - 4], ".bsp") && n < sizeof maps)
		{
			file[l - 4] = 0
			if (!equali(file, cur)) copy(maps[n++], 31, file)
		}
	}
	while (next_file(dir, file, charsmax(file)))
	close_dir(dir)
	if (n) server_cmd("changelevel %s", maps[random(n)])
}

public cmd_hist(id)
{
	new f[160]; formatex(f, charsmax(f), "%s/megamod_historico.txt", a_dir)
	new lines[15][96], n, total
	new fp = fopen(f, "rt")
	if (fp)
	{
		new line[96]
		while (fgets(fp, line, charsmax(line))) { trim(line); if (!line[0]) continue; copy(lines[total % 15], 95, line); total++; }
		fclose(fp)
	}
	n = min(total, 15)
	static motd[3000]
	new len = formatex(motd, charsmax(motd), "<body style=^"background:#111;color:#ddd;font-family:Arial^"><h2 style=^"color:#fc0^">Ultimas partidas</h2><table cellpadding=3 width=100%%><tr style=^"color:#fc0^"><td>Data</td><td>Mapa</td><td>K</td><td>D</td><td>HS</td><td>Kills</td></tr>")
	for (new i = 0; i < n; i++)
	{
		new idx = (total - n + i) % 15
		new p[6][32]
		parse(lines[idx], p[0], 31, p[1], 31, p[2], 31, p[3], 31, p[4], 31, p[5], 31)
		replace(p[0], 31, "_", " ")
		new k = str_to_num(p[2])
		new bar[48]; for (new b = 0; b < min(k, 40); b++) bar[b] = '|'
		len += formatex(motd[len], charsmax(motd) - len, "<tr><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td style=^"color:%s^">%s</td></tr>",
			p[0], p[1], p[2], p[3], p[4], str_to_num(p[5]) ? "#7f7" : "#f77", bar)
	}
	if (!n) len += formatex(motd[len], charsmax(motd) - len, "<tr><td colspan=6>Nenhuma partida ainda. Termine um mapa para aparecer aqui.</td></tr>")
	formatex(motd[len], charsmax(motd) - len, "</table><p>Verde = seu time venceu. Patente: %s. Prestigio: %d</p></body>", Patente[rank_of(g_mmr)], g_prestige)
	show_motd(id, motd, "Historico")
	return PLUGIN_HANDLED
}

public plugin_end() { server_cmd("host_framerate 0"); }
