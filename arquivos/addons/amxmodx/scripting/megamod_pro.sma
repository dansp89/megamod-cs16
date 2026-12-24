/* MegaMod Pro - armas do chao que reaparecem, recompensas por sequencia, maestria por arma,
   treino de granadas, teste de mira com nota, perfis de configuracao e backup automatico.
   Abrir: /pro no chat. Tudo com liga/desliga. */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>
#include "megamod_tiro.inc"

// megamod.sma
native mm_player_file(id, const suffix[], out[], len)

enum _:UFeat { U_ARMORY, U_STREAK, U_MASTERY, U_TRAIL, U_NADES, U_BACKUP, U_WAVEBOSS, U_BOMB }
new const UName[UFeat][] = {
	"Armas do chao reaparecem (8 s)", "Recompensas por sequencia (3, 5 e 7 kills)", "Maestria por arma (/maestria)",
	"Rastro e brilho da maestria", "Treino de granadas (/granadas)", "Backup diario automatico",
	"Chefes a cada 5 ondas de zumbis", "Bomba tensa (contagem, batimento, luz e tela)"
}
new const bool:UDefault[UFeat] = { true, true, true, true, false, true, true, true }
new bool:u_on[UFeat], u_cfg[128], u_dir[128]
new g_hud, g_sprBeam, g_sprExplo, g_msgHostPos, g_msgHostK

/* ---------------- armas do chao ---------------- */
#define MAX_ARM 128
#define ARM_DELAY 8.0
new g_arm[MAX_ARM], g_armCount, Float:g_armGone[MAX_ARM]

/* ---------------- sequencia ---------------- */
new g_streak[33], g_strikes[33], bool:g_gun[33], Float:g_radarEnd[33]
#define PRIMARY_BITS ((1<<CSW_SCOUT)|(1<<CSW_XM1014)|(1<<CSW_MAC10)|(1<<CSW_AUG)|(1<<CSW_UMP45)|(1<<CSW_SG550)|(1<<CSW_GALIL)|(1<<CSW_FAMAS)|(1<<CSW_AWP)|(1<<CSW_MP5NAVY)|(1<<CSW_M249)|(1<<CSW_M3)|(1<<CSW_M4A1)|(1<<CSW_TMP)|(1<<CSW_G3SG1)|(1<<CSW_SG552)|(1<<CSW_AK47)|(1<<CSW_P90))

/* ---------------- maestria ---------------- */
#define MLV 5
new const MKills[MLV] = { 10, 50, 150, 400, 1000 }
new const MName[MLV + 1][] = { "Novato", "Bronze", "Prata", "Ouro", "Diamante", "Mestre" }
new const MColor[MLV + 1][3] = { {0, 0, 0}, {205, 127, 50}, {200, 200, 220}, {255, 200, 0}, {80, 220, 255}, {255, 40, 200} }
new g_mast[33][32]

/* ---------------- granadas / mira ---------------- */
new Float:g_thPos[33][3], Float:g_thAng[33][3], bool:g_thOk[33]
new Float:g_tEnd[33], g_tWpn[33], g_tKills[33], g_tHs[33], g_tShots[33], g_tHits[33], bool:g_tWait[33]
new g_rec[33][32]

new bool:g_delMode[33]

/* ---------------- bomba ---------------- */
#define TASK_BOMB 9500
new Float:g_bombEnd, g_bombSec, Float:g_beat, bool:g_dark, g_msgFade, g_msgShake

public plugin_precache()
{
	g_sprBeam = precache_model("sprites/laserbeam.spr")
	g_sprExplo = precache_model("sprites/zerogxplode.spr")
}

public plugin_init()
{
	register_plugin("MegaMod Pro", "1.0", "local")
	register_cvar("mm_wavebosses", "1")
	register_clcmd("megamod_pro", "cmd_menu")
	cmd("pro", "cmd_menu"); cmd("perfil", "cmd_profile"); cmd("ataque", "cmd_strike"); cmd("maestria", "cmd_mastery")
	cmd("granadas", "cmd_nades"); cmd("voltar", "cmd_back"); cmd("nota", "cmd_test")
	cmd("backup", "cmd_backup"); cmd("restaurar", "cmd_restore")
	register_clcmd("mm_perfil_salvar", "cmd_profile_save")
	register_clcmd("say", "cmd_say")
	register_srvcmd("mm_save_all", "srv_save_all")
	register_srvcmd("mm_reload_all", "srv_reload_all")

	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPre")
	RegisterHam(Ham_TakeDamage, "player", "fw_DmgPost", 1)
	register_forward(FM_SetModel, "fw_SetModel", 1)
	register_event("DeathMsg", "ev_death", "a")
	new wname[32]
	for (new i = CSW_P228; i <= CSW_P90; i++)
	{
		if (i == 2 || i == CSW_HEGRENADE || i == CSW_SMOKEGRENADE || i == CSW_FLASHBANG || i == CSW_C4 || i == CSW_KNIFE) continue
		if (get_weaponname(i, wname, charsmax(wname))) { RegisterHam(Ham_Weapon_PrimaryAttack, wname, "shot_pre"); RegisterHam(Ham_Weapon_PrimaryAttack, wname, "fw_Shoot", 1); }
	}
	g_hud = CreateHudSyncObj()
	g_msgHostPos = get_user_msgid("HostagePos")
	g_msgHostK = get_user_msgid("HostageK")
	g_msgFade = get_user_msgid("ScreenFade")
	g_msgShake = get_user_msgid("ScreenShake")
	register_logevent("ev_planted", 3, "2=Planted_The_Bomb")
	register_logevent("bomb_stop", 3, "2=Defused_The_Bomb")
	register_logevent("bomb_stop", 2, "1=Round_End")
	register_logevent("bomb_stop", 2, "1=Round_Start")
	set_task(1.0, "tick", _, _, _, "b")
	set_task(0.2, "tick_nades", _, _, _, "b")
}

cmd(const name[], const func[])
{
	new s[32]
	formatex(s, charsmax(s), "say /%s", name); register_clcmd(s, func)
	formatex(s, charsmax(s), "mm_%s", name); register_clcmd(s, func)
}

public plugin_cfg()
{
	get_configsdir(u_dir, charsmax(u_dir))
	formatex(u_cfg, charsmax(u_cfg), "%s/megamod_pro_save.txt", u_dir)
	load_cfg()
	make_presets()
	if (u_on[U_BACKUP]) daily_backup()

	new ent = -1
	while (g_armCount < MAX_ARM && (ent = engfunc(EngFunc_FindEntityByString, ent, "classname", "armoury_entity")) > 0) g_arm[g_armCount++] = ent
}

/* ---------------- configuracao ---------------- */

load_cfg()
{
	for (new f = 0; f < UFeat; f++) u_on[f] = UDefault[f]
	new fp = fopen(u_cfg, "rt")
	if (fp)
	{
		new bits[64]; fgets(fp, bits, charsmax(bits)); fclose(fp); trim(bits)
		for (new f = 0; f < UFeat && bits[f]; f++) u_on[f] = (bits[f] == '1')
	}
	set_cvar_num("mm_wavebosses", u_on[U_WAVEBOSS] ? 1 : 0)
}

save_cfg()
{
	new bits[64]
	for (new f = 0; f < UFeat; f++) bits[f] = u_on[f] ? '1' : '0'
	bits[UFeat] = 0
	new fp = fopen(u_cfg, "wt")
	if (fp) { fprintf(fp, "%s^n", bits); fclose(fp); }
	set_cvar_num("mm_wavebosses", u_on[U_WAVEBOSS] ? 1 : 0)
}

public srv_save_all() { save_cfg(); return PLUGIN_CONTINUE; }
public srv_reload_all()
{
	load_cfg()
	for (new id = 1; id <= 32; id++) if (is_user_connected(id) && !is_user_bot(id)) load_player(id)
	return PLUGIN_CONTINUE
}

/* ---------------- menu ---------------- */

public cmd_menu(id) { show_menu_page(id, 0); return PLUGIN_HANDLED; }

show_menu_page(id, page)
{
	new menu = menu_create("\yMegaMod Pro", "menu_h")
	menu_additem(menu, "\yPerfis de configuracao \d(/perfil)", "p")
	menu_additem(menu, "\yTeste de mira com nota \d(/nota)", "n")
	menu_additem(menu, "\yRestaurar um backup \d(/restaurar)", "r")
	new item[96], info[4]
	for (new f = 0; f < UFeat; f++)
	{
		formatex(item, charsmax(item), "%s %s", UName[f], u_on[f] ? "\y[ON]" : "\r[OFF]")
		num_to_str(f, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, page)
}

public menu_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	switch (info[0])
	{
		case 'p': { profile_menu(id, false); return PLUGIN_HANDLED; }
		case 'n': { cmd_test(id); return PLUGIN_HANDLED; }
		case 'r': { cmd_restore(id); return PLUGIN_HANDLED; }
	}
	toggle(id, str_to_num(info))
	show_menu_page(id, item / 7)
	return PLUGIN_HANDLED
}

toggle(id, f)
{
	u_on[f] = u_on[f] ? false : true
	save_cfg()
	client_print_color(id, print_team_default, "^4[Pro]^1 %s: %s", UName[f], u_on[f] ? "^4ON" : "^3OFF")
}

/* ---------------- jogador ---------------- */

public client_putinserver(id)
{
	g_streak[id] = g_strikes[id] = 0
	g_gun[id] = g_thOk[id] = g_tWait[id] = false
	g_radarEnd[id] = g_tEnd[id] = 0.0
	arrayset(g_mast[id], 0, 32); arrayset(g_rec[id], 0, 32)
	if (!is_user_bot(id)) load_player(id) // megamod.amxx vem antes no plugins.ini e ja definiu o arquivo
}

/* uma linha por arma: "arma kills recorde" */
load_player(id)
{
	arrayset(g_mast[id], 0, 32); arrayset(g_rec[id], 0, 32)
	new f[160]
	if (!mm_player_file(id, "maestria", f, charsmax(f))) return
	new fp = fopen(f, "rt")
	if (!fp) return
	new line[48], a[8], b[12], c[12]
	while (fgets(fp, line, charsmax(line)))
	{
		a[0] = b[0] = c[0] = 0
		parse(line, a, charsmax(a), b, charsmax(b), c, charsmax(c))
		new w = str_to_num(a)
		if (w > 0 && w < 32) { g_mast[id][w] = str_to_num(b); g_rec[id][w] = str_to_num(c); }
	}
	fclose(fp)
}

save_player(id)
{
	new f[160]
	if (!mm_player_file(id, "maestria", f, charsmax(f))) return
	new fp = fopen(f, "wt")
	if (!fp) return
	for (new w = 1; w < 32; w++) if (g_mast[id][w] || g_rec[id][w]) fprintf(fp, "%d %d %d^n", w, g_mast[id][w], g_rec[id][w])
	fclose(fp)
}

/* ---------------- armas do chao ---------------- */

tick_armory(Float:now)
{
	if (!u_on[U_ARMORY]) return
	for (new i = 0; i < g_armCount; i++)
	{
		new e = g_arm[i]
		if (!pev_valid(e) || !(pev(e, pev_effects) & EF_NODRAW)) { g_armGone[i] = 0.0; continue; }
		if (g_armGone[i] == 0.0) g_armGone[i] = now
		else if (now - g_armGone[i] >= ARM_DELAY) { g_armGone[i] = 0.0; ExecuteHamB(Ham_CS_Restart, e); }
	}
}

/* ---------------- sequencia de kills ---------------- */

/* so onde as armas sao livres: normal, deathmatch, 1 contra todos, ondas e sobrevivencia */
bool:streak_mode() { new m = get_cvar_num("mm_mode"); return m == 0 || m == 3 || m == 7 || m == 8 || m == 13; }

public fw_Killed(victim, attacker, gib)
{
	g_streak[victim] = g_strikes[victim] = 0
	g_gun[victim] = false
	g_radarEnd[victim] = 0.0
	if (attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker) || is_user_bot(attacker)) return
	if (!u_on[U_STREAK] || !streak_mode() || !is_user_alive(attacker)) return

	new s = ++g_streak[attacker]
	if (s == 3)
	{
		g_radarEnd[attacker] = get_gametime() + 20.0
		reward(attacker, "3 KILLS: RADAR^nInimigos no radar por 20 s")
	}
	else if (s == 5 || (s > 7 && s % 5 == 0))
	{
		g_strikes[attacker]++
		reward(attacker, "%d KILLS: ATAQUE AEREO^nMire no alvo e use /ataque (mm_ataque)", s)
	}
	else if (s == 7)
	{
		g_gun[attacker] = true
		// a primaria atual vai para o chao
		new weps = pev(attacker, pev_weapons), wn[32]
		for (new w = 1; w <= CSW_P90; w++) if ((weps & (1 << w)) && (PRIMARY_BITS & (1 << w)) && get_weaponname(w, wn, charsmax(wn))) engclient_cmd(attacker, "drop", wn)
		set_task(0.2, "give_gun", attacker)
		reward(attacker, "7 KILLS: METRALHADORA^nMunicao infinita ate morrer")
	}
}

reward(id, const fmt[], any:...)
{
	new t[128]; vformat(t, charsmax(t), fmt, 3)
	set_dhudmessage(255, 160, 0, -1.0, 0.32, 0, 0.0, 3.5)
	show_dhudmessage(id, t)
	client_cmd(id, "spk ^"vox/(p110) bizwarn^"")
}

public give_gun(id)
{
	if (!is_user_alive(id) || !g_gun[id]) return
	give_item(id, "weapon_m249")
	cs_set_user_bpammo(id, CSW_M249, 200)
	engclient_cmd(id, "weapon_m249")
}

/* pontos vermelhos no radar: usa a mensagem de refens do proprio jogo */
send_radar(id)
{
	new Float:o[3], CsTeams:me = cs_get_user_team(id)
	for (new p = 1; p <= 32; p++)
	{
		if (p == id || !is_user_alive(p) || cs_get_user_team(p) == me) continue
		pev(p, pev_origin, o)
		message_begin(MSG_ONE_UNRELIABLE, g_msgHostPos, _, id)
		write_byte(id); write_byte(p)
		engfunc(EngFunc_WriteCoord, o[0]); engfunc(EngFunc_WriteCoord, o[1]); engfunc(EngFunc_WriteCoord, o[2])
		message_end()
		message_begin(MSG_ONE_UNRELIABLE, g_msgHostK, _, id)
		write_byte(p)
		message_end()
	}
}

public cmd_strike(id)
{
	if (!is_user_alive(id)) return PLUGIN_HANDLED
	if (g_strikes[id] <= 0) { client_print_color(id, print_team_default, "^4[Pro]^1 Faca ^35 kills^1 sem morrer para ganhar um ataque aereo."); return PLUGIN_HANDLED; }
	g_strikes[id]--
	new hit[3]; get_user_origin(id, hit, 3)
	client_print(id, print_center, "Ataque aereo a caminho!")
	client_cmd(id, "spk weapons/mortar")
	for (new i = 0; i < 8; i++)
	{
		new p[4]
		p[0] = hit[0] + random_num(-160, 160); p[1] = hit[1] + random_num(-160, 160); p[2] = hit[2]; p[3] = id
		set_task(1.0 + 0.2 * float(i), "bomb", 0, p, 4)
	}
	return PLUGIN_HANDLED
}

public bomb(p[], tid)
{
	new owner = p[3], Float:o[3]
	for (new i = 0; i < 3; i++) o[i] = float(p[i])
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BEAMPOINTS)
	write_coord(p[0]); write_coord(p[1]); write_coord(p[2] + 1500)
	write_coord(p[0]); write_coord(p[1]); write_coord(p[2])
	write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(3); write_byte(40); write_byte(0)
	write_byte(255); write_byte(120); write_byte(0); write_byte(220); write_byte(0)
	message_end()
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_EXPLOSION)
	write_coord(p[0]); write_coord(p[1]); write_coord(p[2] + 20)
	write_short(g_sprExplo); write_byte(30); write_byte(15); write_byte(0)
	message_end()
	if (!is_user_connected(owner)) return
	new CsTeams:team = cs_get_user_team(owner)
	for (new v = 1; v <= 32; v++)
	{
		if (!is_user_alive(v) || (v != owner && cs_get_user_team(v) == team)) continue
		new Float:vo[3]; pev(v, pev_origin, vo)
		new Float:d = get_distance_f(o, vo)
		if (d < 260.0) ExecuteHamB(Ham_TakeDamage, v, owner, owner, 130.0 * (1.0 - d / 260.0) * (v == owner ? 0.3 : 1.0), DMG_BLAST)
	}
}

/* ---------------- maestria ---------------- */

mast_level(k) { new l; while (l < MLV && k >= MKills[l]) l++; return l; }

public ev_death()
{
	new k = read_data(1), v = read_data(2), hs = read_data(3)
	if (k < 1 || k > 32 || k == v || !is_user_connected(k) || is_user_bot(k)) return
	new wn[32], full[40]
	read_data(4, wn, charsmax(wn))
	if (equal(wn, "grenade")) copy(wn, charsmax(wn), "hegrenade")
	formatex(full, charsmax(full), "weapon_%s", wn)
	new w = get_weaponid(full)
	if (w < 1 || w > 31) return

	if (g_tEnd[k] > get_gametime() && w == g_tWpn[k]) { g_tKills[k]++; if (hs) g_tHs[k]++; }

	if (!u_on[U_MASTERY]) return
	new old = mast_level(g_mast[k][w])
	g_mast[k][w]++
	save_player(k)
	new now = mast_level(g_mast[k][w])
	if (now == old) return
	strtoupper(wn)
	set_dhudmessage(MColor[now][0], MColor[now][1], MColor[now][2], -1.0, 0.36, 0, 0.0, 4.0)
	show_dhudmessage(k, "MAESTRIA %s: %s^n+%d XP", wn, MName[now], now * 50)
	server_cmd("mm_addxp %d %d", now * 50, k)
}

public cmd_mastery(id)
{
	static motd[1536]
	new len = formatex(motd, charsmax(motd), "<body bgcolor=#111 text=#ddd><h2>Maestria por arma</h2><table cellpadding=2><tr><td>Arma<td>Nivel<td>Kills<td>Proximo<td>Nota")
	// as 12 armas mais usadas
	new bool:used[32]
	for (new r = 0; r < 12; r++)
	{
		new best
		for (new w = 1; w < 32; w++) if (!used[w] && (g_mast[id][w] || g_rec[id][w]) && (!best || g_mast[id][w] > g_mast[id][best])) best = w
		if (!best) break
		used[best] = true
		new wn[32]; get_weaponname(best, wn, charsmax(wn))
		new l = mast_level(g_mast[id][best])
		len += formatex(motd[len], charsmax(motd) - len, "<tr><td>%s<td><font color=#%02x%02x%02x>%s</font><td>%d<td>%d<td>%d", wn[7],
			l ? MColor[l][0] : 150, l ? MColor[l][1] : 150, l ? MColor[l][2] : 150, MName[l], g_mast[id][best], l < MLV ? MKills[l] : 0, g_rec[id][best])
	}
	formatex(motd[len], charsmax(motd) - len, "</table><p>Prata: rastro. Ouro: brilho.")
	show_motd(id, motd, "Maestria")
	return PLUGIN_HANDLED
}

public fw_Shoot(ent)
{
	new id = get_pdata_cbase(ent, 41, 4)
	if (id < 1 || id > 32 || !is_user_alive(id) || is_user_bot(id) || !shot_fired(ent, id)) return
	new w = cs_get_weapon_id(ent)
	if (g_gun[id] && w == CSW_M249) cs_set_weapon_ammo(ent, 100)
	if (g_tEnd[id] > get_gametime() && w == g_tWpn[id]) g_tShots[id]++

	if (!u_on[U_TRAIL] || !u_on[U_MASTERY]) return
	new l = mast_level(g_mast[id][w])
	if (l < 2) return
	new a[3], b[3]
	get_user_origin(id, a, 1); get_user_origin(id, b, 4)
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BEAMPOINTS)
	write_coord(a[0]); write_coord(a[1]); write_coord(a[2] - 6)
	write_coord(b[0]); write_coord(b[1]); write_coord(b[2])
	write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(3); write_byte(4 + 2 * l); write_byte(0)
	write_byte(MColor[l][0]); write_byte(MColor[l][1]); write_byte(MColor[l][2]); write_byte(200); write_byte(0)
	message_end()
	if (l < 3) return
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_DLIGHT)
	write_coord(a[0]); write_coord(a[1]); write_coord(a[2])
	write_byte(12 + 3 * l); write_byte(MColor[l][0]); write_byte(MColor[l][1]); write_byte(MColor[l][2]); write_byte(2); write_byte(20)
	message_end()
}

/* ---------------- dano: treino de granadas e teste de mira ---------------- */

public fw_DmgPre(victim, inflictor, attacker, Float:dmg, bits)
{
	// treinando granadas voce nao se machuca com elas
	if (u_on[U_NADES] && attacker == victim && (bits & (1 << 24)) && !is_user_bot(victim)) return HAM_SUPERCEDE
	return HAM_IGNORED
}

public fw_DmgPost(victim, inflictor, attacker, Float:dmg, bits)
{
	if (attacker < 1 || attacker > 32 || attacker == victim || g_tEnd[attacker] <= get_gametime()) return
	if (get_user_weapon(attacker) == g_tWpn[attacker]) g_tHits[attacker]++
}

/* ---------------- treino de granadas ---------------- */

public cmd_nades(id)
{
	toggle(id, U_NADES)
	if (u_on[U_NADES])
	{
		client_print_color(id, print_team_default, "^4[Granadas]^1 Segure uma granada para ver o caminho. Depois de jogar, ^3/voltar^1 leva ao ponto do arremesso.")
		if (is_user_alive(id)) { give_item(id, "weapon_hegrenade"); give_item(id, "weapon_flashbang"); give_item(id, "weapon_smokegrenade"); }
	}
	return PLUGIN_HANDLED
}

public cmd_back(id)
{
	if (!u_on[U_NADES] || !g_thOk[id] || !is_user_alive(id)) { client_print_color(id, print_team_default, "^4[Granadas]^1 Ligue com ^3/granadas^1 e jogue uma granada primeiro."); return PLUGIN_HANDLED; }
	set_pev(id, pev_velocity, Float:{0.0, 0.0, 0.0})
	engfunc(EngFunc_SetOrigin, id, g_thPos[id])
	set_pev(id, pev_angles, g_thAng[id]); set_pev(id, pev_v_angle, g_thAng[id])
	set_pev(id, pev_fixangle, 1)
	return PLUGIN_HANDLED
}

public fw_SetModel(ent, const model[])
{
	if (!u_on[U_NADES] || !pev_valid(ent)) return
	new give
	if (equal(model, "models/w_hegrenade.mdl")) give = CSW_HEGRENADE
	else if (equal(model, "models/w_flashbang.mdl")) give = CSW_FLASHBANG
	else if (equal(model, "models/w_smokegrenade.mdl")) give = CSW_SMOKEGRENADE
	else return
	static cls[16]; pev(ent, pev_classname, cls, charsmax(cls))
	if (!equal(cls, "grenade")) return
	new id = pev(ent, pev_owner)
	if (id < 1 || id > 32 || !is_user_alive(id) || is_user_bot(id)) return
	pev(id, pev_origin, g_thPos[id]); pev(id, pev_v_angle, g_thAng[id])
	g_thOk[id] = true
	new p[1]; p[0] = give
	set_task(1.5, "give_nade", id, p, 1)
}

public give_nade(p[], id)
{
	if (!u_on[U_NADES] || !is_user_alive(id)) return
	new wn[32]; get_weaponname(p[0], wn, charsmax(wn)); give_item(id, wn)
}

/* mesma conta que o jogo faz ao arremessar */
public tick_nades()
{
	if (!u_on[U_NADES]) return
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id) || is_user_bot(id)) continue
		new w = get_user_weapon(id)
		if (w != CSW_HEGRENADE && w != CSW_FLASHBANG && w != CSW_SMOKEGRENADE) continue

		new Float:ang[3], Float:pun[3], Float:fwd[3], Float:pos[3], Float:ofs[3], Float:v[3], Float:nx[3], Float:n[3]
		pev(id, pev_v_angle, ang); pev(id, pev_punchangle, pun)
		ang[0] += pun[0]; ang[1] += pun[1]
		ang[0] = ang[0] < 0.0 ? -10.0 + ang[0] * (80.0 / 90.0) : -10.0 + ang[0] * (100.0 / 90.0)
		new Float:speed = floatmin((90.0 - ang[0]) * 6.0, 750.0)
		engfunc(EngFunc_MakeVectors, ang); global_get(glb_v_forward, fwd)
		pev(id, pev_origin, pos); pev(id, pev_view_ofs, ofs); pev(id, pev_velocity, v)
		for (new i = 0; i < 3; i++) { pos[i] += ofs[i] + fwd[i] * 16.0; v[i] += fwd[i] * speed; }

		new Float:grav = get_cvar_float("sv_gravity") * (w == CSW_HEGRENADE ? 0.55 : 0.5)
		new steps = w == CSW_SMOKEGRENADE ? 40 : 30
		new Float:last[3]; last = pos
		new tr = create_tr2()
		for (new s = 1; s <= steps; s++)
		{
			v[2] -= grav * 0.05
			for (new i = 0; i < 3; i++) nx[i] = pos[i] + v[i] * 0.05
			engfunc(EngFunc_TraceLine, pos, nx, IGNORE_MONSTERS, id, tr)
			new Float:fr; get_tr2(tr, TR_flFraction, fr)
			if (fr < 1.0)
			{
				get_tr2(tr, TR_vecEndPos, nx); get_tr2(tr, TR_vecPlaneNormal, n)
				new Float:back = (v[0] * n[0] + v[1] * n[1] + v[2] * n[2]) * 1.3
				for (new i = 0; i < 3; i++) { v[i] = (v[i] - n[i] * back) * (n[2] > 0.7 ? 0.8 : 1.0); nx[i] += n[i]; }
			}
			pos = nx
			if (s % 3 == 0 || fr < 1.0 || s == steps) { path_beam(id, last, pos, s == steps); last = pos; }
		}
		free_tr2(tr)
	}
}

path_beam(id, const Float:a[3], const Float:b[3], bool:end)
{
	message_begin(MSG_ONE_UNRELIABLE, SVC_TEMPENTITY, _, id)
	write_byte(TE_BEAMPOINTS)
	engfunc(EngFunc_WriteCoord, a[0]); engfunc(EngFunc_WriteCoord, a[1]); engfunc(EngFunc_WriteCoord, a[2])
	engfunc(EngFunc_WriteCoord, b[0]); engfunc(EngFunc_WriteCoord, b[1]); engfunc(EngFunc_WriteCoord, end ? b[2] + 40.0 : b[2])
	write_short(g_sprBeam); write_byte(0); write_byte(0); write_byte(3); write_byte(end ? 20 : 6); write_byte(0)
	write_byte(end ? 255 : 80); write_byte(end ? 60 : 255); write_byte(80); write_byte(200); write_byte(0)
	message_end()
}

/* ---------------- teste de mira: 60 s com nota ---------------- */

public cmd_test(id)
{
	if (get_cvar_num("mm_mode") != 9)
	{
		client_cmd(id, "mm_mira")
		client_print_color(id, print_team_default, "^4[Mira]^1 Entrando no Treino de mira. O teste comeca em 8 s com a arma que estiver na sua mao.")
		if (!g_tWait[id]) { g_tWait[id] = true; set_task(8.0, "start_test", id + 8000); }
		return PLUGIN_HANDLED
	}
	if (!g_tWait[id]) { g_tWait[id] = true; set_task(3.0, "start_test", id + 8000); client_print(id, print_center, "Teste em 3 s: escolha a arma!"); }
	return PLUGIN_HANDLED
}

public start_test(tid)
{
	new id = tid - 8000
	g_tWait[id] = false
	if (!is_user_alive(id)) { if (is_user_connected(id)) client_print_color(id, print_team_default, "^4[Mira]^1 Entre no jogo e use ^3/nota^1 de novo."); return; }
	new w = get_user_weapon(id)
	if (w < 1 || w > 31 || w == CSW_KNIFE || w == CSW_C4 || w == CSW_HEGRENADE || w == CSW_FLASHBANG || w == CSW_SMOKEGRENADE)
	{ client_print_color(id, print_team_default, "^4[Mira]^1 Segure uma arma de fogo e use ^3/nota^1 de novo."); return; }
	g_tWpn[id] = w
	g_tKills[id] = g_tHs[id] = g_tShots[id] = g_tHits[id] = 0
	g_tEnd[id] = get_gametime() + 60.0
	set_task(60.0, "end_test", id + 8100)
	client_cmd(id, "spk ^"vox/(p100) go^"")
}

public end_test(tid)
{
	new id = tid - 8100
	if (!is_user_connected(id)) return
	g_tEnd[id] = 0.0
	new acc = g_tShots[id] ? min(g_tHits[id] * 100 / g_tShots[id], 100) : 0
	// metade dos pontos vem das kills, a outra metade depende da precisao
	new score = (g_tKills[id] * 100 + g_tHs[id] * 50) * (50 + acc / 2) / 100
	static const grade[][] = { "D", "C", "B", "A", "S" }
	new g = score >= 3000 ? 4 : score >= 2000 ? 3 : score >= 1200 ? 2 : score >= 600 ? 1 : 0
	new wn[32], w = g_tWpn[id]; get_weaponname(w, wn, charsmax(wn))
	new bool:rec = score > g_rec[id][w]
	if (rec) { g_rec[id][w] = score; save_player(id); server_cmd("mm_addxp 50 %d", id); }
	set_dhudmessage(255, 215, 0, -1.0, 0.25, 0, 0.0, 7.0)
	show_dhudmessage(id, "NOTA %s - %d pontos%s^n%d kills, %d headshots, %d%% de precisao", grade[g], score, rec ? " (NOVO RECORDE)" : "", g_tKills[id], g_tHs[id], acc)
	client_print_color(id, print_team_default, "^4[Mira]^1 %s: nota ^3%s^1, ^4%d^1 pontos (recorde %d). Repita com ^3/nota^1.", wn[7], grade[g], score, g_rec[id][w])
}

/* ---------------- bomba tensa ----------------
   Coracao cada vez mais rapido; nos ultimos 20 s a tela pulsa em vermelho; nos ultimos 10 s
   sirene, contagem em voz, tremor e luzes falhando (no maximo ~2 vezes por segundo). */

public ev_planted()
{
	if (!u_on[U_BOMB]) return
	g_bombEnd = get_gametime() + get_cvar_float("mp_c4timer")
	g_bombSec = 9999
	g_beat = 0.0
	remove_task(TASK_BOMB)
	set_task(0.1, "bomb_tick", TASK_BOMB, _, _, "b")
}

public bomb_stop()
{
	remove_task(TASK_BOMB)
	if (g_dark) { g_dark = false; server_cmd("mm_light"); }
}

public bomb_tick()
{
	new Float:now = get_gametime(), Float:left = g_bombEnd - now
	if (left <= 0.0) { bomb_stop(); return; }
	new sec = floatround(left, floatround_ceil)
	if (sec != g_bombSec)
	{
		g_bombSec = sec
		static const nums[][] = { "", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten" }
		if (sec <= 10)
		{
			client_cmd(0, "spk ^"fvox/%s^"", nums[sec])
			if (sec == 10 || sec == 5) client_cmd(0, "spk ambience/siren")
			set_dhudmessage(255, sec > 5 ? 120 : 0, 0, -1.0, 0.16, 0, 0.0, 0.9, 0.0, 0.1)
			show_dhudmessage(0, "%d", sec)
		}
		else if (sec == 30 || sec == 20)
		{
			client_cmd(0, "spk ^"fvox/%s seconds^"", sec == 30 ? "thirty" : "twenty")
			set_dhudmessage(255, 160, 0, -1.0, 0.16, 0, 0.0, 2.5)
			show_dhudmessage(0, "A BOMBA EXPLODE EM %d SEGUNDOS", sec)
		}
	}
	if (now < g_beat) return

	// de um batimento a cada 1,5 s ate dois por segundo
	g_beat = now + floatclamp(left / 25.0, 0.5, 1.5)
	client_cmd(0, "spk player/heartbeat1")
	if (left > 20.0) return
	new alpha = left > 10.0 ? 35 : 80
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id) || is_user_bot(id)) continue
		message_begin(MSG_ONE_UNRELIABLE, g_msgFade, _, id)
		write_short(1 << 11); write_short(0); write_short(0)
		write_byte(200); write_byte(0); write_byte(0); write_byte(alpha)
		message_end()
		if (left > 10.0) continue
		message_begin(MSG_ONE_UNRELIABLE, g_msgShake, _, id)
		write_short((left > 5.0 ? 2 : 5) << 12); write_short(1 << 11); write_short(60 << 8)
		message_end()
	}
	if (left <= 10.0) { g_dark = g_dark ? false : true; if (g_dark) engfunc(EngFunc_LightStyle, 0, "e"); else server_cmd("mm_light"); }
}

/* ---------------- laco de 1 s ---------------- */

public tick()
{
	new Float:now = get_gametime()
	tick_armory(now)
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_alive(id) || is_user_bot(id)) continue
		if (g_radarEnd[id] > now) send_radar(id)
		if (g_tEnd[id] > now)
		{
			set_hudmessage(255, 255, 0, -1.0, 0.12, 0, 0.0, 1.1, 0.0, 0.0, -1)
			ShowSyncHudMsg(id, g_hud, "TESTE: %d s   Kills %d   HS %d", floatround(g_tEnd[id] - now), g_tKills[id], g_tHs[id])
		}
	}
}

public client_disconnected(id)
{
	remove_task(id); remove_task(id + 8000); remove_task(id + 8100)
	g_tEnd[id] = 0.0
}

/* ======================================================================
   PERFIS: configs/megamod_perfis/<nome>.txt, linhas "arquivo|conteudo"
   ====================================================================== */

new const PFiles[][] = { "megamod_save.txt", "megamod_extras_save.txt", "megamod_plus_save.txt", "megamod_arena_save.txt", "megamod_pro_save.txt" }

profile_path(const name[], out[], len) { formatex(out, len, "%s/megamod_perfis/%s.txt", u_dir, name); }

/* so letras, numeros, - e _ ; devolve false se nao sobrar nada */
bool:clean_name(name[])
{
	new j
	for (new i = 0; name[i] && j < 20; i++) if (isalnum(name[i]) || name[i] == '_' || name[i] == '-') name[j++] = tolower(name[i])
	name[j] = 0
	return j > 0
}

make_presets()
{
	new d[160]; formatex(d, charsmax(d), "%s/megamod_perfis", u_dir)
	if (dir_exists(d)) return
	mkdir(d)
	write_profile("classico", "0 1 00000000000000000000000010000001", "0 0000000000000000000", "00000000000", "00000000000000000", "00000100", 9)
	write_profile("treino", "0 1 11111111001100000111111110111111", "0 1110011111111111111", "11001100001", "00000001111111111", "10111101", 5)
	write_profile("zoeira", "0 0 11101111111100000111100110111111", "0 1111111111111111111", "11111100111", "00000001111111111", "11110111", 12)
}

write_profile(const name[], const a[], const b[], const c[], const d[], const e[], bots)
{
	new f[160]; profile_path(name, f, charsmax(f))
	new fp = fopen(f, "wt")
	if (!fp) return
	fprintf(fp, "%s|%s^n", PFiles[0], a); fprintf(fp, "%s|%s^n", PFiles[1], b); fprintf(fp, "%s|%s^n", PFiles[2], c)
	fprintf(fp, "%s|%s^n", PFiles[3], d); fprintf(fp, "%s|%s^n", PFiles[4], e); fprintf(fp, "bots|%d^n", bots)
	fclose(fp)
}

save_profile(id, name[])
{
	if (!clean_name(name)) { client_print_color(id, print_team_default, "^4[Perfil]^1 Use letras e numeros no nome. Ex.: ^3/perfil salvar amigos"); return; }
	server_cmd("mm_save_all"); server_exec() // garante que os arquivos estao em dia
	new f[160], src[160], line[128]; profile_path(name, f, charsmax(f))
	new fp = fopen(f, "wt")
	if (!fp) { client_print_color(id, print_team_default, "^4[Perfil]^1 Nao deu para salvar."); return; }
	for (new i = 0; i < sizeof PFiles; i++)
	{
		formatex(src, charsmax(src), "%s/%s", u_dir, PFiles[i])
		new fs = fopen(src, "rt")
		if (!fs) continue
		line[0] = 0; fgets(fs, line, charsmax(line)); fclose(fs); trim(line)
		fprintf(fp, "%s|%s^n", PFiles[i], line)
	}
	fprintf(fp, "bots|%d^n", get_cvar_num("bot_quota"))
	fclose(fp)
	client_print_color(id, print_team_default, "^4[Perfil]^1 Salvo como ^3%s^1. Para usar: ^3/perfil %s", name, name)
}

apply_profile(id, name[])
{
	new f[160], line[160], file[64], val[96]
	if (clean_name(name)) profile_path(name, f, charsmax(f))
	new fp = f[0] ? fopen(f, "rt") : 0
	if (!fp) { client_print_color(id, print_team_default, "^4[Perfil]^1 Nao existe esse perfil. Veja a lista em ^3/perfil"); return; }
	new bots = -1
	while (fgets(fp, line, charsmax(line)))
	{
		trim(line)
		strtok2(line, file, charsmax(file), val, charsmax(val), '|')
		if (equal(file, "bots")) { bots = clamp(str_to_num(val), 0, 31); continue; }
		for (new i = 0; i < sizeof PFiles; i++)
		{
			if (!equal(file, PFiles[i])) continue // so aceita os arquivos conhecidos
			new dst[160]; formatex(dst, charsmax(dst), "%s/%s", u_dir, file)
			new fd = fopen(dst, "wt")
			if (fd) { fprintf(fd, "%s^n", val); fclose(fd); }
		}
	}
	fclose(fp)
	if (bots >= 0) server_cmd("bot_quota %d", bots)
	server_cmd("mm_reload_all")
	client_print_color(0, print_team_default, "^4[Perfil]^1 Usando o perfil ^3%s", name)
}

public cmd_say(id)
{
	new a[48]; read_args(a, charsmax(a)); remove_quotes(a); trim(a)
	if (!equali(a, "/perfil ", 8)) return PLUGIN_CONTINUE
	profile_command(id, a[8])
	return PLUGIN_HANDLED
}

public cmd_profile(id)
{
	new a[48]; read_argv(0, a, charsmax(a))
	if (equali(a, "mm_perfil") && read_argc() > 1) { read_args(a, charsmax(a)); remove_quotes(a); trim(a); profile_command(id, a); }
	else profile_menu(id, false)
	return PLUGIN_HANDLED
}

profile_command(id, const text[])
{
	new w[24], rest[24]
	strtok2(text, w, charsmax(w), rest, charsmax(rest), ' ', TRIM_FULL)
	if (equali(w, "salvar")) save_profile(id, rest)
	else if (equali(w, "apagar"))
	{
		new f[160]
		if (clean_name(rest)) profile_path(rest, f, charsmax(f))
		if (f[0] && file_exists(f)) { delete_file(f); client_print_color(id, print_team_default, "^4[Perfil]^1 Apagado: ^3%s", rest); }
		else client_print_color(id, print_team_default, "^4[Perfil]^1 Nao existe esse perfil.")
	}
	else apply_profile(id, w)
}

public cmd_profile_save(id)
{
	new a[32]; read_args(a, charsmax(a)); remove_quotes(a); trim(a)
	save_profile(id, a)
	return PLUGIN_HANDLED
}

profile_menu(id, bool:del)
{
	g_delMode[id] = del
	new menu = menu_create(del ? "\rApagar qual perfil?" : "\yPerfis \d(escolha para usar)", "profile_h")
	new dir[160], file[64]
	formatex(dir, charsmax(dir), "%s/megamod_perfis", u_dir)
	new dh = open_dir(dir, file, charsmax(file))
	if (dh)
	{
		do
		{
			new l = strlen(file)
			if (l > 4 && l < 28 && equali(file[l - 4], ".txt")) { file[l - 4] = 0; menu_additem(menu, file, file); }
		}
		while (next_file(dh, file, charsmax(file)))
		close_dir(dh)
	}
	if (!del)
	{
		menu_additem(menu, "\ySalvar a configuracao atual...", "+")
		menu_additem(menu, "\rApagar um perfil...", "-")
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
}

public profile_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[32], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	if (g_delMode[id])
	{
		new t[48]; formatex(t, charsmax(t), "apagar %s", info)
		profile_command(id, t)
		profile_menu(id, false)
	}
	else if (equal(info, "+"))
	{
		client_print_color(id, print_team_default, "^4[Perfil]^1 Digite o nome e aperte Enter.")
		client_cmd(id, "messagemode mm_perfil_salvar")
	}
	else if (equal(info, "-")) profile_menu(id, true)
	else apply_profile(id, info)
	return PLUGIN_HANDLED
}

/* ======================================================================
   BACKUP: configs/megamod_backup/<AAAAMMDD>/ (guarda os 7 ultimos dias)
   ====================================================================== */

#define KEEP_DAYS 7

copy_file(const src[], const dst[])
{
	new a = fopen(src, "rb")
	if (!a) return
	new b = fopen(dst, "wb")
	if (!b) { fclose(a); return; }
	static buf[512]
	new n
	while ((n = fread_blocks(a, buf, sizeof buf, BLOCK_CHAR)) > 0) fwrite_blocks(b, buf, n, BLOCK_CHAR)
	fclose(a); fclose(b)
}

/* copia megamod_*.txt de uma pasta para outra */
copy_all(const from[], const to[], bool:any)
{
	new file[64], src[200], dst[200]
	if (!dir_exists(from)) return
	if (!dir_exists(to)) mkdir(to)
	new dirname[200]; copy(dirname, charsmax(dirname), from)
	new dh = open_dir(dirname, file, charsmax(file))
	if (!dh) return
	do
	{
		new l = strlen(file)
		if (l < 5 || !equali(file[l - 4], ".txt") || (!any && !equali(file, "megamod_", 8)) || equali(file, "megamod_treino.txt")) continue
		formatex(src, charsmax(src), "%s/%s", from, file)
		formatex(dst, charsmax(dst), "%s/%s", to, file)
		copy_file(src, dst)
	}
	while (next_file(dh, file, charsmax(file)))
	close_dir(dh)
}

make_backup(const name[])
{
	new root[160], d[170], a[180], b[180]
	formatex(root, charsmax(root), "%s/megamod_backup", u_dir)
	if (!dir_exists(root)) mkdir(root)
	formatex(d, charsmax(d), "%s/%s", root, name)
	copy_all(u_dir, d, false)
	formatex(a, charsmax(a), "%s/megamod_jogadores", u_dir); formatex(b, charsmax(b), "%s/jogadores", d)
	copy_all(a, b, true)
}

/* pastas de backup (so nomes AAAAMMDD), da mais nova para a mais velha */
list_backups(days[], maxn)
{
	new root[160], file[64], n
	formatex(root, charsmax(root), "%s/megamod_backup", u_dir)
	new dh = open_dir(root, file, charsmax(file))
	if (!dh) return 0
	do { if (strlen(file) == 8 && is_str_num(file) && n < maxn) days[n++] = str_to_num(file); }
	while (next_file(dh, file, charsmax(file)))
	close_dir(dh)
	SortIntegers(days, n, Sort_Descending)
	return n
}

daily_backup()
{
	new today[12], d[180]; get_time("%Y%m%d", today, charsmax(today))
	formatex(d, charsmax(d), "%s/megamod_backup/%s", u_dir, today)
	if (dir_exists(d)) return
	make_backup(today)
	new days[32], n = list_backups(days, sizeof days)
	for (new i = KEEP_DAYS; i < n; i++)
	{
		formatex(d, charsmax(d), "%s/megamod_backup/%d/jogadores", u_dir, days[i]); wipe(d)
		formatex(d, charsmax(d), "%s/megamod_backup/%d", u_dir, days[i]); wipe(d)
	}
}

/* apaga so os .txt e depois a pasta (que so sai se ficou vazia) */
wipe(const dir[])
{
	new files[40][64], n, file[64], p[256]
	if (!dir_exists(dir)) return
	new dirname[200]; copy(dirname, charsmax(dirname), dir)
	new dh = open_dir(dirname, file, charsmax(file))
	if (!dh) return
	do { new l = strlen(file); if (l > 4 && equali(file[l - 4], ".txt") && n < sizeof files) copy(files[n++], 63, file); }
	while (next_file(dh, file, charsmax(file)))
	close_dir(dh)
	for (new i = 0; i < n; i++) { formatex(p, charsmax(p), "%s/%s", dir, files[i]); delete_file(p); }
	rmdir(dir)
}

public cmd_backup(id)
{
	server_cmd("mm_save_all"); server_exec()
	new today[12]; get_time("%Y%m%d", today, charsmax(today))
	make_backup(today)
	client_print_color(id, print_team_default, "^4[Backup]^1 Progresso e configuracoes guardados. Para voltar: ^3/restaurar")
	return PLUGIN_HANDLED
}

public cmd_restore(id)
{
	if (id != 1 && !is_dedicated_server()) { client_print_color(id, print_team_default, "^4[Backup]^1 So o dono do jogo pode restaurar."); return PLUGIN_HANDLED; }
	new days[32], n = list_backups(days, sizeof days)
	if (!n) { client_print_color(id, print_team_default, "^4[Backup]^1 Ainda nao ha backup. Crie um com ^3/backup"); return PLUGIN_HANDLED; }
	new menu = menu_create("\yRestaurar qual dia?^n\dTroca o progresso e as configuracoes atuais", "restore_h")
	new item[32], info[12]
	for (new i = 0; i < n; i++)
	{
		formatex(item, charsmax(item), "%02d/%02d/%04d", days[i] % 100, days[i] / 100 % 100, days[i] / 10000)
		num_to_str(days[i], info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Cancelar")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

public restore_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[12], a, cb, d[180], j[190], k[180]
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	server_cmd("mm_save_all"); server_exec()
	make_backup("antes_de_restaurar") // da para voltar atras copiando essa pasta
	formatex(d, charsmax(d), "%s/megamod_backup/%s", u_dir, info)
	copy_all(d, u_dir, false)
	formatex(j, charsmax(j), "%s/jogadores", d); formatex(k, charsmax(k), "%s/megamod_jogadores", u_dir)
	copy_all(j, k, true)
	server_cmd("mm_reload_all")
	client_print_color(0, print_team_default, "^4[Backup]^1 Restaurado o dia ^3%s^1.", info)
	return PLUGIN_HANDLED
}
