/* MegaMod - recursos extras para jogo offline, com menu liga/desliga.
   Abrir menu: digite /menu no chat, ou "megamod" no console (bind F3 megamod). */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fun>
#include <fakemeta>
#include <hamsandwich>
#include "megamod_tiro.inc"

#define HIT_HEAD 1
new g_hpBefore[33]

enum _:Feat {
	F_HPLIST, F_DMG, F_DIR, F_SPEEDO, F_STATS, F_C4,
	F_STREAK, F_CHAT, F_TRACER, F_BLOOD,
	F_MONEY, F_RESPAWN, F_HSONLY, F_FREEZEBOTS, F_BALANCE,
	F_GOD, F_NOCLIP,
	F_ZINFECT, F_ZRANDOM,
	F_ZCLASSES, F_ZFROST, F_SPRAY, F_INFAMMO, F_KILLINFO, F_RANK, F_BOTNAMES,
	F_AUTOMODE,
	F_SHOP, F_LEVELS, F_ACHIEV, F_BOTCHAT,
	F_KEEPWEP
}
new const FeatName[Feat][] = {
	"Vida de todos (lista)", "Dano causado/recebido", "Direcao do dano", "Velocimetro", "Estatisticas", "Timer da C4",
	"Anuncios (headshot, multi kill...)", "Chat colorido ao matar", "Balas tracantes (rajadas luminosas)", "Sangue extra",
	"Dinheiro infinito + comprar em qualquer lugar", "Respawn automatico", "So headshot conta", "Congelar bots", "Auto-balancear times",
	"God mode (imortal)", "Noclip (voar)",
	"Infeccao (morto por zumbi vira zumbi)", "Sortear primeiro zumbi",
	"Classes de zumbi (rapido/tanque/saltador)", "Granada de gelo para humanos", "Treino de spray (marca onde cada tiro bate)", "Municao infinita",
	"Resumo de quem te matou", "Ranking salvo (/rank)", "Nomes e armas dos bots (arquivo)",
	"Modo automatico pelo mapa (zm_ = zumbi, awp_ = AWP...)",
	"Loja com pontos (/loja)", "Niveis e XP (bonus de vida por nivel)", "Conquistas (/conquistas)", "Bots falam no chat",
	"Manter armas ao renascer (respawn e Deathmatch)"
}
new const bool:FeatDefault[Feat] = {
	true, true, true, false, true, true,
	true, true, false, false,
	false, false, false, false, false,
	false, false,
	true, true,
	true, true, false, false, true, true, false,
	true,
	true, true, true, true,
	true
}

/* Categorias do menu (cada uma vira um submenu) */
new const CAT_TELA[]   = { F_HPLIST, F_DMG, F_DIR, F_KILLINFO, F_SPEEDO, F_STATS, F_RANK, F_C4, F_STREAK, F_CHAT, F_TRACER, F_BLOOD }
new const CAT_TREINO[] = { F_MONEY, F_RESPAWN, F_KEEPWEP, F_HSONLY, F_INFAMMO, F_SPRAY, F_GOD, F_NOCLIP }
new const CAT_ZUMBI[]  = { F_ZINFECT, F_ZRANDOM, F_ZCLASSES, F_ZFROST }
new const CAT_PROG[]   = { F_SHOP, F_LEVELS, F_ACHIEV, F_BOTCHAT }
enum { C_TELA, C_TREINO, C_ZUMBI, C_PROG }
new g_curCat[33]

enum { M_NORMAL, M_KNIFE, M_AWP, M_RANDOM, M_GUNGAME, M_ZOMBIE, M_HNS, M_ONEVSALL, M_WAVES, M_AIMTRAIN, M_DEATHRUN, M_FURIEN, M_PAINTBALL, M_SURVIVAL, M_TEAMGG, M_BR, M_PROPS, M_COUNT }
new const ModeName[M_COUNT][] = { "Normal", "So faca", "So AWP", "Deathmatch armas aleatorias", "Gun Game", "Zumbi", "Esconde-esconde", "1 contra todos",
	"Ondas de zumbis", "Treino de mira", "Deathrun (mapas deathrun_)", "Furien (TR invisiveis e rapidos)", "Paintball", "Sobrevivencia (sem respawn, cada vez mais bots)",
	"Gun Game em time", "Battle royale (a zona fecha)", "Prop hunt (TR viram objetos)" }
new const ModeCmd[M_COUNT][] = { "/normal", "/faca", "/awp", "/dm", "/gungame", "/zumbi", "/esconde", "/1vstodos", "/ondas", "/mira", "/deathrun", "/furien", "/paintball", "/sobrevivencia", "/ggtime", "/br", "/props" }
new const DirectCmd[][] = { "loja", "rank", "nivel", "conquistas", "tracantes", "tr", "ct" }
new const DiffName[4][] = { "Facil", "Normal", "Dificil", "Expert" }

new const GG_WEAPONS[][] = {
	"weapon_glock18", "weapon_usp", "weapon_p228", "weapon_deagle", "weapon_fiveseven", "weapon_elite",
	"weapon_m3", "weapon_xm1014", "weapon_mac10", "weapon_tmp", "weapon_mp5navy", "weapon_ump45", "weapon_p90",
	"weapon_galil", "weapon_famas", "weapon_ak47", "weapon_m4a1", "weapon_sg552", "weapon_aug",
	"weapon_scout", "weapon_awp", "weapon_g3sg1", "weapon_sg550", "weapon_m249", "weapon_hegrenade", "weapon_knife"
}
new const RANDOM_PRIMARY[][] = {
	"weapon_m3", "weapon_xm1014", "weapon_mp5navy", "weapon_p90", "weapon_galil", "weapon_famas",
	"weapon_ak47", "weapon_m4a1", "weapon_sg552", "weapon_aug", "weapon_scout", "weapon_awp", "weapon_m249"
}

new bool:g_on[Feat], g_mode, g_userMode, g_diff = 1, g_cfgfile[128]
new g_hudList, g_hudDmg, g_hudRecv, g_hudInfo
new g_kills[33], g_deaths[33], g_hs[33], g_shots[33], g_hits[33], g_streak[33], g_gg[33]
new Float:g_c4end
new g_sprBlood, g_sprSpray, g_buyzone, g_sprDot, g_sprBeam
#define MAX_MAPS 256
new g_mapNames[MAX_MAPS][32], g_mapCat[MAX_MAPS], g_mapCount, g_mapCatSel[33]
new g_points[33], Float:g_boostEnd[33], Float:g_ddEnd[33], g_wave = 1, Float:g_aimStart, g_aimKills
enum { TR_OFF, TR_ON, TR_DONE }
new g_trActive   // treino dos mapas
new g_survBase = 3, g_surv
#define TGG_KILLS 3   // kills do time para passar de arma
new g_tgg[2], g_tggK[2]
#define XP_PER_LEVEL 200
#define MAX_LEVEL 50
enum { A_FIRST, A_HS10, A_HS100, A_K100, A_K1000, A_STREAK5, A_STREAK10, A_KNIFE5, A_WAVE5, A_WAVE10, A_GUNGAME, A_LVL10, A_LVL25, A_COUNT }
new g_dmgTo[33][33], g_hitsTo[33][33]
new Float:g_zspeed[33], bool:g_frozen[33]

/* armas guardadas na morte para devolver no respawn (bits CSW_) */
#define GUN_BITS ~((1<<CSW_KNIFE)|(1<<CSW_C4)|(1<<CSW_HEGRENADE)|(1<<CSW_FLASHBANG)|(1<<CSW_SMOKEGRENADE)|(1<<2)|1)
#define PISTOL_BITS ((1<<CSW_P228)|(1<<CSW_ELITE)|(1<<CSW_FIVESEVEN)|(1<<CSW_USP)|(1<<CSW_GLOCK18)|(1<<CSW_DEAGLE))
#define NADE_BITS ((1<<CSW_HEGRENADE)|(1<<CSW_FLASHBANG)|(1<<CSW_SMOKEGRENADE))
new g_savedWeps[33], g_lifeNades[33], bool:g_clearWeps
new const MaxAmmo[31] = { 0, 52, 0, 90, 1, 32, 1, 100, 90, 1, 120, 100, 100, 90, 90, 90, 100, 120, 30, 120, 200, 32, 90, 120, 90, 2, 35, 90, 90, 0, 100 }

/* ranking salvo em configs/megamod_rank.txt */
enum { RK_KILLS, RK_DEATHS, RK_HS, RK_BESTKILLS, RK_BESTSTREAK, RK_XP, RK_ACH, RK_KNIFE, RK_WAVE, RK_SURV, RK_COUNT }
new g_rk[33][RK_COUNT], g_rankfile[33][160] // um progresso por jogador; o dono do jogo usa megamod_rank.txt

/* nomes/armas dos bots em configs/megamod_bots.txt */
#define MAX_BOTNAMES 32
new g_botNames[MAX_BOTNAMES][32], g_botWeps[MAX_BOTNAMES][24], g_botCount, g_botNext
new g_botWeapon[33][24]

/* Sons de anuncio: se existir cstrike/sound/megamod/<nome>.wav ele e usado;
   senao toca o som alternativo que ja vem no jogo. */
enum { S_HEADSHOT, S_FIRSTBLOOD, S_HUMILIATION, S_DOUBLE, S_TRIPLE, S_MULTI, S_ULTRA, S_MONSTER, S_GODLIKE,
	S_UNSTOPPABLE, S_RAMPAGE, S_DOMINATING, S_HOLYSHIT, S_WICKED, S_LUDICROUS, S_PREPARE, S_PAYBACK, S_COUNT }
new const SndFile[S_COUNT][] = { "headshot", "firstblood", "humiliation", "doublekill", "triplekill", "multikill", "ultrakill", "monsterkill", "godlike",
	"unstoppable", "rampage", "dominating", "holyshit", "wickedsick", "ludicrouskill", "prepare", "payback" }
new const SndFallback[S_COUNT][] = {
	"radio/bot/cooked/impressive", "radio/bot/killed_him", "vox/(p80) kill",
	"vox/two kill", "vox/three kill", "vox/four kill", "vox/five kill", "vox/six kill", "vox/seven kill",
	"vox/seven kill", "vox/seven kill", "vox/seven kill", "vox/seven kill", "vox/seven kill", "vox/seven kill", "", ""
}
new g_lastKiller[33] // quem te matou por ultimo (anuncio de revanche)
new bool:g_hasSnd[S_COUNT], bool:g_firstBlood

play_announce(snd)
{
	if (g_hasSnd[snd]) client_cmd(0, "spk ^"megamod/%s^"", SndFile[snd])
	else if (SndFallback[snd][0]) client_cmd(0, "spk ^"%s^"", SndFallback[snd])
}

public plugin_precache()
{
	new path[64]
	for (new i = 0; i < S_COUNT; i++)
	{
		formatex(path, charsmax(path), "sound/megamod/%s.wav", SndFile[i])
		if (file_exists(path))
		{
			formatex(path, charsmax(path), "megamod/%s.wav", SndFile[i])
			precache_sound(path)
			g_hasSnd[i] = true
		}
	}
	g_sprBlood = precache_model("sprites/blood.spr")
	g_sprSpray = precache_model("sprites/bloodspray.spr")
	g_sprDot = precache_model("sprites/hotglow.spr")
	g_sprBeam = precache_model("sprites/laserbeam.spr")

	// zona de compra invisivel cobrindo o mapa todo (ligada/desligada via solid)
	g_buyzone = engfunc(EngFunc_CreateNamedEntity, engfunc(EngFunc_AllocString, "func_buyzone"))
	if (pev_valid(g_buyzone))
	{
		dllfunc(DLLFunc_Spawn, g_buyzone)
		set_buyzone_size()
		set_pev(g_buyzone, pev_solid, SOLID_NOT)
	}
}

set_buyzone_size()
{
	new Float:mins[3] = {-8192.0, -8192.0, -8192.0}, Float:maxs[3] = {8192.0, 8192.0, 8192.0}
	engfunc(EngFunc_SetSize, g_buyzone, mins, maxs)
}

public plugin_init()
{
	register_plugin("MegaMod", "1.0", "local")
	register_cvar("mm_level", "1")
	register_cvar("mm_mode", "0")
	register_cvar("mm_respawn", "0")
	register_cvar("mm_wave", "1")
	register_srvcmd("mm_save_all", "srv_save_all")
	register_srvcmd("mm_reload_all", "srv_reload_all")
	register_srvcmd("mm_addxp", "srv_addxp")
	register_srvcmd("mm_addpoints", "srv_addpoints")
	register_srvcmd("mm_setdiff", "srv_setdiff")

	register_clcmd("megamod", "cmd_menu")
	register_clcmd("say /menu", "cmd_menu")
	register_clcmd("say /mm", "cmd_menu")
	register_clcmd("say /god", "cmd_god")
	register_clcmd("say /noclip", "cmd_noclip")
	register_clcmd("say /restart", "cmd_restart")
	register_clcmd("say", "cmd_say")

	// comandos diretos de console: mm_<comando> faz o mesmo que /<comando> no chat
	register_clcmd("mm_menu", "cmd_menu")
	register_clcmd("mm_god", "cmd_god")
	register_clcmd("mm_noclip", "cmd_noclip")
	register_clcmd("mm_restart", "cmd_restart")
	register_clcmd("mm_mapas", "cmd_maps")
	register_clcmd("mm_treinar", "cmd_train")
	register_clcmd("say /treinar", "cmd_train")
	register_clcmd("chooseteam", "cmd_chooseteam")
	register_clcmd("jointeam", "cmd_chooseteam")
	register_clcmd("mm_bots", "cmd_bots")
	register_clcmd("mm_ajuda", "cmd_console_help")
	new ccmd[32]
	for (new m = 0; m < M_COUNT; m++) { formatex(ccmd, charsmax(ccmd), "mm_%s", ModeCmd[m][1]); register_clcmd(ccmd, "cmd_direct"); }
	for (new i = 0; i < sizeof DirectCmd; i++) { formatex(ccmd, charsmax(ccmd), "mm_%s", DirectCmd[i]); register_clcmd(ccmd, "cmd_direct"); }

	RegisterHam(Ham_Spawn, "player", "fw_Spawn", 1)
	RegisterHam(Ham_Killed, "player", "fw_KilledPre")
	RegisterHam(Ham_Killed, "player", "fw_Killed", 1)
	RegisterHam(Ham_Item_AddToPlayer, "weapon_hegrenade", "fw_NadeAdded", 1)
	RegisterHam(Ham_Item_AddToPlayer, "weapon_flashbang", "fw_NadeAdded", 1)
	RegisterHam(Ham_Item_AddToPlayer, "weapon_smokegrenade", "fw_NadeAdded", 1)
	register_event("TextMsg", "ev_restarting", "a", "2&#Game_will_restart", "2&#Game_Commencing")
	RegisterHam(Ham_TraceAttack, "player", "fw_TraceAttack")
	RegisterHam(Ham_CS_Player_ResetMaxSpeed, "player", "fw_ResetSpeed", 1)
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamagePre")
	RegisterHam(Ham_TakeDamage, "player", "fw_TakeDamagePost", 1)
	register_event("DeathMsg", "ev_death", "a")
	register_event("HLTV", "ev_newround", "a", "1=0", "2=0")
	register_logevent("ev_planted", 3, "2=Planted_The_Bomb")
	register_logevent("ev_bombgone", 3, "2=Defused_The_Bomb")
	register_logevent("ev_bombgone", 2, "1=Round_End")
	register_logevent("ev_bombgone", 2, "1=Round_Start")
	register_logevent("ev_roundstart", 2, "1=Round_Start")
	register_logevent("ev_ctwin", 6, "3=CTs_Win")
	register_logevent("ev_surv_ct", 6, "3=CTs_Win")
	register_logevent("ev_surv_t", 6, "3=Terrorists_Win")
	register_logevent("ev_twin", 6, "3=Terrorists_Win")

	new wname[32]
	for (new i = CSW_P228; i <= CSW_P90; i++)
	{
		if (i == CSW_HEGRENADE || i == CSW_SMOKEGRENADE || i == CSW_FLASHBANG || i == CSW_C4 || i == CSW_KNIFE || i == 2)
			continue
		if (get_weaponname(i, wname, charsmax(wname)))
			{ RegisterHam(Ham_Weapon_PrimaryAttack, wname, "shot_pre"); RegisterHam(Ham_Weapon_PrimaryAttack, wname, "fw_Shoot", 1); }
	}

	g_hudList = CreateHudSyncObj()
	g_hudDmg = CreateHudSyncObj()
	g_hudRecv = CreateHudSyncObj()
	g_hudInfo = CreateHudSyncObj()

	set_task(0.5, "task_list", _, _, _, "b")
	set_task(0.1, "task_info", _, _, _, "b")
	set_task(3.0, "task_money", _, _, _, "b")
}

public plugin_cfg()
{
	get_configsdir(g_cfgfile, charsmax(g_cfgfile))
	add(g_cfgfile, charsmax(g_cfgfile), "/megamod_save.txt")
	load_settings()
	load_botnames()
	load_maps()
	set_cvar_num("mm_mode", g_mode)
	auto_mode_for_map()
	apply_server_settings()
	train_load()
}

load_settings()
{
	for (new f = 0; f < Feat; f++) g_on[f] = FeatDefault[f]

	// formato: "<modo> <dificuldade> <f0><f1>...<fN>" (ex: 0 1 11101...)
	new fp = fopen(g_cfgfile, "rt")
	if (fp)
	{
		new line[128], smode[8], sdiff[8], sbits[64]
		fgets(fp, line, charsmax(line))
		fclose(fp)
		trim(line)
		parse(line, smode, charsmax(smode), sdiff, charsmax(sdiff), sbits, charsmax(sbits))
		g_mode = g_userMode = clamp(str_to_num(smode), 0, M_COUNT - 1)
		g_diff = clamp(str_to_num(sdiff), 0, 3)
		new len = strlen(sbits)
		for (new f = 0; f < Feat && f < len; f++) g_on[f] = (sbits[f] == '1')
	}
}

save_settings()
{
	new bits[64]
	for (new f = 0; f < Feat; f++) bits[f] = g_on[f] ? '1' : '0'
	bits[Feat] = 0
	new fp = fopen(g_cfgfile, "wt")
	if (!fp) return
	fprintf(fp, "%d %d %s^n", g_userMode, g_diff, bits) // modo escolhido, nao o automatico do mapa
	fclose(fp)
}

apply_server_settings()
{
	set_cvar_num("mm_respawn", respawn_active() ? 1 : 0) // lido pelo Extras (duelo de faca)
	server_cmd("bot_stop %d", (g_on[F_FREEZEBOTS] || g_mode == M_AIMTRAIN) ? 1 : 0)
	// o jogo nunca barra a sua troca de time; quem equilibra e o balance_teams(), mexendo so nos bots
	server_cmd("mp_autoteambalance 0;mp_limitteams 0")
	server_cmd("mp_buytime %s", g_on[F_MONEY] ? "99" : "1.5")
	if (pev_valid(g_buyzone))
	{
		set_pev(g_buyzone, pev_solid, g_on[F_MONEY] ? SOLID_TRIGGER : SOLID_NOT)
		set_buyzone_size() // reaplica o tamanho para relinkar no mundo
	}
	server_cmd("bot_difficulty %d", g_diff)

	new players[32], n
	get_players(players, n, "ach")
	for (new i = 0; i < n; i++) apply_player_toggles(players[i])
}

apply_player_toggles(id)
{
	if (!is_user_alive(id) || is_user_bot(id)) return
	set_user_godmode(id, g_on[F_GOD] ? 1 : 0)
	set_user_noclip(id, g_on[F_NOCLIP] ? 1 : 0)
}

/* ---------------- Menu ---------------- */
/* Menu principal curto (1 pagina) com submenus por categoria. */

public cmd_menu(id)
{
	new menu = menu_create("\yMegaMod^n\dEscolha uma categoria", "menu_handler")
	new item[96]
	formatex(item, charsmax(item), "Modo de jogo: \y%s", ModeName[g_mode])
	menu_additem(menu, item, "m")
	formatex(item, charsmax(item), "Tela \d(vida, dano, estatisticas, anuncios) \y%d/%d ON", count_on(CAT_TELA, sizeof CAT_TELA), sizeof CAT_TELA)
	menu_additem(menu, item, "t")
	formatex(item, charsmax(item), "Treino e trapacas \d(god, noclip, dinheiro...) \y%d/%d ON", count_on(CAT_TREINO, sizeof CAT_TREINO), sizeof CAT_TREINO)
	menu_additem(menu, item, "tr")
	formatex(item, charsmax(item), "Bots \d(%d bots, %s)", get_cvar_num("bot_quota"), DiffName[g_diff])
	menu_additem(menu, item, "b")
	formatex(item, charsmax(item), "Opcoes do modo Zumbi \y%d/%d ON", count_on(CAT_ZUMBI, sizeof CAT_ZUMBI), sizeof CAT_ZUMBI)
	menu_additem(menu, item, "z")
	formatex(item, charsmax(item), "Progresso \d(loja, nivel, conquistas, chat dos bots) \y%d/%d ON", count_on(CAT_PROG, sizeof CAT_PROG), sizeof CAT_PROG)
	menu_additem(menu, item, "p")
	formatex(item, charsmax(item), "Mapas \d(%d instalados, por categoria)", g_mapCount)
	menu_additem(menu, item, "map")
	menu_additem(menu, "Extras \d(gancho, jetpack, minas, herois, clima...)", "x")
	menu_additem(menu, "Acoes \d(reiniciar, time, desligar tudo...)", "a")
	menu_setprop(menu, MPROP_PERPAGE, 0) // tudo numa pagina so
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE) // sem paginacao o Sair so aparece forcado
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

count_on(const cat[], n)
{
	new c
	for (new i = 0; i < n; i++) if (g_on[cat[i]]) c++
	return c
}

public menu_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[8], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)

	if (equal(info, "m")) mode_menu(id)
	else if (equal(info, "t")) cat_menu(id, C_TELA, 0)
	else if (equal(info, "tr")) cat_menu(id, C_TREINO, 0)
	else if (equal(info, "z")) cat_menu(id, C_ZUMBI, 0)
	else if (equal(info, "p")) cat_menu(id, C_PROG, 0)
	else if (equal(info, "b")) bots_menu(id)
	else if (equal(info, "map")) mapcat_menu(id)
	else if (equal(info, "x")) more_menu(id)
	else if (equal(info, "a")) actions_menu(id)
	return PLUGIN_HANDLED
}

/* ---- submenu de categoria: lista de recursos ON/OFF ---- */

cat_menu(id, cat, page)
{
	static const titles[][] = { "\yTela", "\yTreino e trapacas", "\yOpcoes do modo Zumbi", "\yProgresso" }
	new menu = menu_create(titles[cat], "cat_handler")
	new item[96], info[8], n
	n = cat_size(cat)
	for (new i = 0; i < n; i++)
	{
		new f = cat_feat(cat, i)
		formatex(item, charsmax(item), "%s %s", FeatName[f], g_on[f] ? "\y[ON]" : "\r[OFF]")
		num_to_str(f, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_additem(menu, "\yLigar todos desta lista", "all1")
	menu_additem(menu, "\rDesligar todos desta lista", "all0")
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	g_curCat[id] = cat
	menu_display(id, menu, page)
}

cat_size(cat)
{
	switch (cat) { case C_TELA: return sizeof CAT_TELA; case C_TREINO: return sizeof CAT_TREINO; case C_PROG: return sizeof CAT_PROG; }
	return sizeof CAT_ZUMBI
}

cat_feat(cat, i)
{
	switch (cat) { case C_TELA: return CAT_TELA[i]; case C_TREINO: return CAT_TREINO[i]; case C_PROG: return CAT_PROG[i]; }
	return CAT_ZUMBI[i]
}

public cat_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[8], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	new cat = g_curCat[id]

	if (equal(info, "all", 3))
	{
		new bool:v = (info[3] == '1')
		for (new i = 0; i < cat_size(cat); i++) g_on[cat_feat(cat, i)] = v
		client_print_color(id, print_team_default, "^4[MegaMod]^1 Todos desta lista: %s", v ? "^4ON" : "^3OFF")
	}
	else
	{
		new f = str_to_num(info)
		g_on[f] = g_on[f] ? false : true
		client_print_color(id, print_team_default, "^4[MegaMod]^1 %s: %s", FeatName[f], g_on[f] ? "^4ON" : "^3OFF")
	}
	apply_server_settings()
	save_settings()
	cat_menu(id, cat, item / 7)
	return PLUGIN_HANDLED
}

/* ---- submenu de bots ---- */

bots_menu(id)
{
	new menu = menu_create("\yBots", "bots_handler")
	new item[64]
	formatex(item, charsmax(item), "Dificuldade: \y%s \d(trocar)", DiffName[g_diff])
	menu_additem(menu, item, "d")
	formatex(item, charsmax(item), "Adicionar bot \d(agora: %d)", get_cvar_num("bot_quota"))
	menu_additem(menu, item, "+")
	menu_additem(menu, "Remover bot", "-")
	formatex(item, charsmax(item), "%s %s", FeatName[F_FREEZEBOTS], g_on[F_FREEZEBOTS] ? "\y[ON]" : "\r[OFF]")
	menu_additem(menu, item, "f")
	formatex(item, charsmax(item), "%s %s", FeatName[F_BALANCE], g_on[F_BALANCE] ? "\y[ON]" : "\r[OFF]")
	menu_additem(menu, item, "bal")
	formatex(item, charsmax(item), "%s %s", FeatName[F_BOTNAMES], g_on[F_BOTNAMES] ? "\y[ON]" : "\r[OFF]")
	menu_additem(menu, item, "nm")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, 0)
}

public bots_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[8], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)

	if (equal(info, "d"))
	{
		g_diff = (g_diff + 1) % 4
		server_cmd("bot_difficulty %d;bot_kick;bot_quota %d", g_diff, get_cvar_num("bot_quota"))
		client_print_color(0, print_team_default, "^4[MegaMod]^1 Bots: ^3%s", DiffName[g_diff])
	}
	else if (equal(info, "+")) server_cmd("bot_quota %d", get_cvar_num("bot_quota") + 1)
	else if (equal(info, "-")) server_cmd("bot_quota %d", max(0, get_cvar_num("bot_quota") - 1))
	else if (equal(info, "f")) g_on[F_FREEZEBOTS] = g_on[F_FREEZEBOTS] ? false : true
	else if (equal(info, "bal")) g_on[F_BALANCE] = g_on[F_BALANCE] ? false : true
	else if (equal(info, "nm")) { g_on[F_BOTNAMES] = g_on[F_BOTNAMES] ? false : true; if (g_on[F_BOTNAMES]) client_print_color(id, print_team_default, "^4[MegaMod]^1 Vale para bots novos: use Remover/Adicionar bot. Edite configs/megamod_bots.txt"); }
	apply_server_settings()
	save_settings()
	set_task(0.2, "reopen_bots", id) // espera o bot_quota aplicar para mostrar o numero certo
	return PLUGIN_HANDLED
}

public reopen_bots(id) { if (is_user_connected(id)) bots_menu(id); }

/* ---- submenu de acoes ---- */

actions_menu(id)
{
	new menu = menu_create("\yAcoes", "actions_handler")
	menu_additem(menu, "Reiniciar partida", "r")
	menu_additem(menu, "Trocar de mapa \d(por categoria)", "map")
	menu_additem(menu, "Ir para o time TR \d(zumbis)", "gt")
	menu_additem(menu, "Ir para o time CT \d(humanos)", "gc")
	menu_additem(menu, "Zerar estatisticas", "z")
	menu_additem(menu, "\rDesligar TUDO \d(volta ao CS normal)", "off")
	menu_additem(menu, "Restaurar configuracao padrao", "def")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, 0)
}

public actions_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[8], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)

	if (equal(info, "r")) { cmd_restart(id); return PLUGIN_HANDLED; }
	if (equal(info, "map")) { mapcat_menu(id); return PLUGIN_HANDLED; }
	if (equal(info, "gt")) { force_team(id, CS_TEAM_T); return PLUGIN_HANDLED; }
	if (equal(info, "gc")) { force_team(id, CS_TEAM_CT); return PLUGIN_HANDLED; }
	if (equal(info, "z")) { reset_stats_all(); client_print_color(id, print_team_default, "^4[MegaMod]^1 Estatisticas zeradas."); }
	else if (equal(info, "off"))
	{
		for (new f = 0; f < Feat; f++) g_on[f] = false
		apply_server_settings()
		save_settings()
		client_print_color(0, print_team_default, "^4[MegaMod]^1 Tudo desligado. Modo: ^3Normal")
		set_mode(M_NORMAL)
		return PLUGIN_HANDLED
	}
	else if (equal(info, "def"))
	{
		for (new f = 0; f < Feat; f++) g_on[f] = FeatDefault[f]
		apply_server_settings()
		save_settings()
		client_print_color(id, print_team_default, "^4[MegaMod]^1 Configuracao padrao restaurada.")
	}
	actions_menu(id)
	return PLUGIN_HANDLED
}

/* ---- submenu de modos ---- */

mode_menu(id)
{
	new menu = menu_create("\yEscolha o modo de jogo", "mode_handler")
	new item[64], info[4]
	for (new m = 0; m < M_COUNT; m++)
	{
		formatex(item, charsmax(item), "%s%s", ModeName[m], m == g_mode ? " \y(atual)" : "")
		num_to_str(m, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	formatex(item, charsmax(item), "%s %s", FeatName[F_AUTOMODE], g_on[F_AUTOMODE] ? "\y[ON]" : "\r[OFF]")
	menu_additem(menu, item, "auto")
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, 0)
}

public mode_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[4], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	if (equal(info, "auto"))
	{
		g_on[F_AUTOMODE] = g_on[F_AUTOMODE] ? false : true
		save_settings()
		client_print_color(id, print_team_default, "^4[MegaMod]^1 Modo automatico pelo mapa: %s", g_on[F_AUTOMODE] ? "^4ON" : "^3OFF")
		mode_menu(id)
		return PLUGIN_HANDLED
	}
	set_mode(str_to_num(info))
	return PLUGIN_HANDLED
}

/* ---------------- Mapas ---------------- */
/* Le a pasta maps do PC e agrupa por tipo, assim funciona com qualquer mapa instalado. */

enum { MC_CLASSIC, MC_AWP, MC_AIM, MC_ZM, MC_HNS, MC_HL, MC_FUN, MC_VEH, MC_OTHER, MC_COUNT }
new const MapCatName[MC_COUNT][] = { "Classicos (de_ cs_ as_)", "AWP (awp_)", "Mira (aim_ fy_)", "Zumbi (zm_)",
	"Esconde-esconde (hns_)", "Arenas Half-Life", "Diversao (surf_ kz_ he_ deathrun_)", "Veiculos (carros, jipes, tanques)", "Outros" }

map_category(const m[])
{
	if (containi(m, "crossfire") != -1 || containi(m, "stalkyard") != -1 || containi(m, "datacore") != -1
		|| containi(m, "blackmesa") != -1 || containi(m, "bounce") != -1 || containi(m, "snark") != -1) return MC_HL
	if (containi(m, "jeep") != -1 || containi(m, "_cars") != -1 || containi(m, "tank") != -1 || containi(m, "vehicle") != -1) return MC_VEH
	if (equali(m, "de_", 3) || equali(m, "cs_", 3) || equali(m, "as_", 3)) return MC_CLASSIC
	if (equali(m, "awp_", 4)) return MC_AWP
	if (equali(m, "aim_", 4) || equali(m, "fy_", 3)) return MC_AIM
	if (equali(m, "zm_", 3) || equali(m, "ze_", 3)) return MC_ZM
	if (equali(m, "hns_", 4)) return MC_HNS
	if (equali(m, "surf_", 5) || equali(m, "kz_", 3) || equali(m, "bhop_", 5) || equali(m, "he_", 3) || equali(m, "35hp", 4) || equali(m, "deathrun_", 9) || equali(m, "dr_", 3)) return MC_FUN
	return MC_OTHER
}

load_maps()
{
	new fname[64], len
	new dh = open_dir("maps", fname, charsmax(fname))
	if (!dh) return
	do
	{
		len = strlen(fname)
		if (len > 4 && equali(fname[len - 4], ".bsp") && g_mapCount < MAX_MAPS)
		{
			fname[len - 4] = 0
			copy(g_mapNames[g_mapCount], 31, fname)
			g_mapCat[g_mapCount] = map_category(fname)
			g_mapCount++
		}
	}
	while (next_file(dh, fname, charsmax(fname)))
	close_dir(dh)
}

mapcat_menu(id)
{
	new menu = menu_create("\yMapas - escolha o tipo", "mapcat_handler")
	new item[64], info[4], left = train_missing()
	if (left || g_trActive)
	{
		if (g_trActive) copy(item, charsmax(item), "\rParar o treino dos mapas")
		else formatex(item, charsmax(item), "\yTreinar mapas novos \d(faltam %d)", left)
		menu_additem(menu, item, "tr")
	}
	for (new c = 0; c < MC_COUNT; c++)
	{
		new n = 0
		for (new i = 0; i < g_mapCount; i++) if (g_mapCat[i] == c) n++
		if (!n) continue
		formatex(item, charsmax(item), "%s \d(%d)", MapCatName[c], n)
		num_to_str(c, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, 0)
}

public mapcat_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[4], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	if (equal(info, "tr")) { cmd_train(id); return PLUGIN_HANDLED; }
	g_mapCatSel[id] = str_to_num(info)
	maplist_menu(id)
	return PLUGIN_HANDLED
}

maplist_menu(id)
{
	new title[64]
	formatex(title, charsmax(title), "\y%s", MapCatName[g_mapCatSel[id]])
	new menu = menu_create(title, "maplist_handler")
	new info[8], cur[32]
	get_mapname(cur, charsmax(cur))
	for (new i = 0; i < g_mapCount; i++)
	{
		if (g_mapCat[i] != g_mapCatSel[id]) continue
		num_to_str(i, info, charsmax(info))
		if (equali(cur, g_mapNames[i]))
		{
			new item[48]; formatex(item, charsmax(item), "%s \y(atual)", g_mapNames[i])
			menu_additem(menu, item, info)
		}
		else menu_additem(menu, g_mapNames[i], info)
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, 0)
}

public maplist_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); mapcat_menu(id); return PLUGIN_HANDLED; }
	new info[8], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	new i = str_to_num(info)
	client_print_color(0, print_team_default, "^4[MegaMod]^1 Trocando para ^3%s^1... (mapa novo: os bots podem levar ~1 min aprendendo o mapa na 1a vez)", g_mapNames[i])
	set_task(2.0, "do_changelevel", i)
	return PLUGIN_HANDLED
}

public do_changelevel(i) { server_cmd("changelevel %s", g_mapNames[i]); }

/* ---------------- Treino dos mapas ----------------
   Os bots aprendem um mapa so uma vez (gera maps/<mapa>.nav). Aqui o jogo passa sozinho
   por todos os que ainda nao tem .nav. O estado fica em arquivo porque cada troca de mapa
   recarrega o plugin. */

#define TASK_TRAIN 9100
#define TRAIN_TIMEOUT 600   // segundos por mapa antes de pular
new g_trFile[128], g_trStart, g_trQuota, g_trJoin, g_trLimit, g_trReturn[32], g_trTries[MAX_MAPS]

bool:has_nav(i)
{
	new path[64]; formatex(path, charsmax(path), "maps/%s.nav", g_mapNames[i])
	return bool:file_exists(path)
}

train_missing()
{
	new n
	for (new i = 0; i < g_mapCount; i++) if (!has_nav(i)) n++
	return n
}

map_index(const m[])
{
	for (new i = 0; i < g_mapCount; i++) if (equali(g_mapNames[i], m)) return i
	return -1
}

/* formato: "estado hora quota entrar tempo mapaDeVolta" e depois "mapa tentativas" por linha */
train_save()
{
	new fp = fopen(g_trFile, "wt")
	if (!fp) return
	fprintf(fp, "%d %d %d %d %d %s^n", g_trActive, get_systime(), g_trQuota, g_trJoin, g_trLimit, g_trReturn)
	for (new i = 0; i < g_mapCount; i++) if (g_trTries[i]) fprintf(fp, "%s %d^n", g_mapNames[i], g_trTries[i])
	fclose(fp)
}

train_load()
{
	get_configsdir(g_trFile, charsmax(g_trFile))
	add(g_trFile, charsmax(g_trFile), "/megamod_treino.txt")
	new fp = fopen(g_trFile, "rt")
	if (!fp) return
	new line[96], p[5][16], m[32], t[8]
	fgets(fp, line, charsmax(line)); trim(line)
	parse(line, p[0], 15, p[1], 15, p[2], 15, p[3], 15, p[4], 15, g_trReturn, charsmax(g_trReturn))
	while (fgets(fp, line, charsmax(line)))
	{
		m[0] = 0; t[0] = 0
		parse(line, m, charsmax(m), t, charsmax(t))
		new i = map_index(m)
		if (i >= 0) g_trTries[i] = str_to_num(t)
	}
	fclose(fp)
	g_trActive = str_to_num(p[0])
	g_trQuota = str_to_num(p[2]); g_trJoin = str_to_num(p[3]); g_trLimit = str_to_num(p[4])
	if (g_trActive == TR_OFF) return

	// jogo fechado no meio do treino: nao retoma sozinho na proxima vez
	if (get_systime() - str_to_num(p[1]) > 180) { g_trActive = TR_OFF; train_save(); return; }
	if (g_trActive == TR_DONE)
	{
		g_trActive = TR_OFF
		train_save()
		set_task(8.0, "train_report")
		return
	}
	train_cvars()
	set_task(3.0, "train_begin", TASK_TRAIN + 1)
}

/* um bot basta para comecar o aprendizado, mesmo com voce ainda sem time */
train_cvars() { server_cmd("bot_join_after_player 0;mp_timelimit 0;bot_quota 1"); }

train_restore() { server_cmd("bot_join_after_player %d;mp_timelimit %d;bot_quota %d", g_trJoin, g_trLimit, g_trQuota); }

public cmd_train(id)
{
	if (g_trActive)
	{
		remove_task(TASK_TRAIN); remove_task(TASK_TRAIN + 1)
		g_trActive = TR_OFF
		train_restore()
		train_save()
		client_print_color(0, print_team_default, "^4[Treino]^1 Parado. Faltam ^3%d^1 mapas; use ^3/treinar^1 para continuar.", train_missing())
		return PLUGIN_HANDLED
	}
	new left = train_missing()
	if (!left) { client_print_color(id, print_team_default, "^4[Treino]^1 Os bots ja conhecem todos os mapas instalados."); return PLUGIN_HANDLED; }

	g_trActive = TR_ON
	g_trQuota = get_cvar_num("bot_quota"); g_trJoin = get_cvar_num("bot_join_after_player"); g_trLimit = get_cvar_num("mp_timelimit")
	get_mapname(g_trReturn, charsmax(g_trReturn))
	arrayset(g_trTries, 0, MAX_MAPS)
	train_cvars()
	train_save()
	client_print_color(0, print_team_default, "^4[Treino]^1 Bots vao aprender ^3%d^1 mapas sozinhos. Pode deixar o jogo aberto; ^3/treinar^1 para parar.", left)
	set_task(3.0, "train_begin", TASK_TRAIN + 1)
	return PLUGIN_HANDLED
}

public train_begin()
{
	new cur[32]; get_mapname(cur, charsmax(cur))
	new i = map_index(cur)
	// ja aprendido, ou o jogo recarregou este mapa 2x sem conseguir: segue para o proximo
	if (i < 0 || has_nav(i) || g_trTries[i] >= 2) { train_next(); return; }
	g_trTries[i]++
	g_trStart = get_systime()
	train_save()
	set_task(5.0, "train_tick", TASK_TRAIN, _, _, "b")
}

public train_tick()
{
	new cur[32]; get_mapname(cur, charsmax(cur))
	new i = map_index(cur), secs = get_systime() - g_trStart
	train_save() // atualiza a hora: mostra que o treino continua vivo
	if (has_nav(i) || secs > TRAIN_TIMEOUT)
	{
		remove_task(TASK_TRAIN)
		set_task(4.0, "train_next", TASK_TRAIN + 1)
		return
	}
	client_print(0, print_center, "Treinando %s: %d s (faltam %d mapas)", cur, secs, train_missing())
}

public train_next()
{
	for (new i = 0; i < g_mapCount; i++)
	{
		if (has_nav(i) || g_trTries[i] || !is_map_valid(g_mapNames[i])) continue
		train_save()
		server_cmd("changelevel %s", g_mapNames[i])
		return
	}
	g_trActive = TR_DONE
	train_restore()
	train_save()
	server_cmd("changelevel %s", g_trReturn)
}

public train_report()
{
	new ok, fail, names[128]
	for (new i = 0; i < g_mapCount; i++)
	{
		if (has_nav(i)) { if (g_trTries[i]) ok++; continue; }
		fail++
		if (names[0]) add(names, charsmax(names), ", ")
		add(names, charsmax(names), g_mapNames[i])
	}
	client_print_color(0, print_team_default, "^4[Treino]^1 Pronto! Mapas aprendidos: ^3%d^1. Sem sucesso: ^3%d", ok, fail)
	if (fail) client_print_color(0, print_team_default, "^4[Treino]^1 Nao deu: %s", names)
}

/* Ao carregar um mapa, escolhe o modo pelo tipo (sem salvar como escolha fixa) */
auto_mode_for_map()
{
	if (!g_on[F_AUTOMODE]) return
	new m[32]; get_mapname(m, charsmax(m))
	new newmode = M_NORMAL
	if (equali(m, "zm_", 3) || equali(m, "ze_", 3)) newmode = M_ZOMBIE
	else if (equali(m, "awp_", 4)) newmode = M_AWP
	else if (equali(m, "hns_", 4)) newmode = M_HNS
	else if (equali(m, "fy_", 3) || equali(m, "aim_", 4)) newmode = M_RANDOM
	else if (equali(m, "he_", 3) || equali(m, "35hp", 4)) newmode = M_KNIFE
	else if (equali(m, "deathrun_", 9) || equali(m, "dr_", 3)) newmode = M_DEATHRUN
	else return // mapas classicos/outros: mantem o modo que voce escolheu
	g_mode = newmode
	set_cvar_num("mm_mode", g_mode)
	set_task(5.0, "announce_automode")
}

public announce_automode()
{
	client_print_color(0, print_team_default, "^4[MegaMod]^1 Modo automatico para este mapa: ^3%s^1 (mude em /menu > Modo de jogo)", ModeName[g_mode])
}

set_mode(m)
{
	g_mode = g_userMode = clamp(m, 0, M_COUNT - 1)
	set_cvar_num("mm_mode", g_mode)
	if (g_mode == M_SURVIVAL) surv_start()
	arrayset(g_gg, 0, sizeof g_gg)
	save_settings()
	apply_server_settings()
	client_print_color(0, print_team_default, "^4[MegaMod]^1 Modo: ^3%s^1 - reiniciando a rodada...", ModeName[g_mode])
	if (g_mode == M_ZOMBIE)
	{
		if (g_on[F_ZRANDOM])
			client_print_color(0, print_team_default, "^4[MegaMod]^1 Todos comecam humanos. O primeiro zumbi e sorteado em 10 s!")
		else
			client_print_color(0, print_team_default, "^4[MegaMod]^1 Zumbis = time ^3TR^1. Para ser zumbi, use ^3/tr")
	}
	set_wave(1)
	arrayset(g_tgg, 0, 2); arrayset(g_tggK, 0, 2)
	switch (g_mode)
	{
		case M_WAVES:    client_print_color(0, print_team_default, "^4[MegaMod]^1 Voce (CT) contra ondas de bots zumbis. Cada onda vencida deixa os zumbis mais fortes. Use ^3/loja")
		case M_AIMTRAIN: client_print_color(0, print_team_default, "^4[MegaMod]^1 Bots parados. Mate o mais rapido que puder; o tempo por kill aparece na tela.")
		case M_TEAMGG:   client_print_color(0, print_team_default, "^4[MegaMod]^1 A cada %d kills do time, todos trocam de arma. Vence o time que passar por todas.", TGG_KILLS)
		case M_BR:       client_print_color(0, print_team_default, "^4[MegaMod]^1 Pegue armas pelo mapa e fique dentro da zona. So um sobrevive!")
		case M_PROPS:    client_print_color(0, print_team_default, "^4[MegaMod]^1 TRs viram objetos e se escondem. CTs cacam: cada tiro errado tira vida.")
		case M_DEATHRUN: client_print_color(0, print_team_default, "^4[MegaMod]^1 Use num mapa deathrun_ (/menu > Mapas). 1 TR ativa as armadilhas, CTs correm.")
	}
	server_cmd("sv_restart 2")
}

/* ---------------- Comandos de chat ---------------- */

public cmd_god(id)    { g_on[F_GOD] = g_on[F_GOD] ? false : true; apply_player_toggles(id); save_settings(); client_print_color(id, print_team_default, "^4[MegaMod]^1 God mode %s", g_on[F_GOD] ? "^4ON" : "^3OFF"); return PLUGIN_HANDLED; }
public cmd_noclip(id) { g_on[F_NOCLIP] = g_on[F_NOCLIP] ? false : true; apply_player_toggles(id); save_settings(); client_print_color(id, print_team_default, "^4[MegaMod]^1 Noclip %s", g_on[F_NOCLIP] ? "^4ON" : "^3OFF"); return PLUGIN_HANDLED; }
public cmd_restart(id){ reset_stats_all(); server_cmd("sv_restart 1"); return PLUGIN_HANDLED; }

public cmd_say(id)
{
	new args[32]
	read_args(args, charsmax(args))
	remove_quotes(args)
	return run_command(id, args)
}

/* mm_loja no console -> /loja */
public cmd_direct(id)
{
	new cmd[32], args[32]
	read_argv(0, cmd, charsmax(cmd))
	formatex(args, charsmax(args), "/%s", cmd[3])
	run_command(id, args)
	return PLUGIN_HANDLED
}

public cmd_maps(id) { mapcat_menu(id); return PLUGIN_HANDLED; }

public cmd_bots(id)
{
	new a[8]; read_argv(1, a, charsmax(a))
	if (a[0]) server_cmd("bot_quota %d", clamp(str_to_num(a), 0, 31))
	else bots_menu(id)
	return PLUGIN_HANDLED
}

public cmd_console_help(id)
{
	console_print(id, "===== COMANDOS DE CONSOLE MegaMod =====")
	console_print(id, "Menus: mm_menu mm_mapas mm_extras mm_plus mm_arena")
	console_print(id, "Mapas: mm_treinar - bots aprendem todos os mapas que faltam (repita para parar)")
	console_print(id, "Modos:")
	for (new m = 0; m < M_COUNT; m++) console_print(id, "  mm_%s - %s", ModeCmd[m][1], ModeName[m])
	console_print(id, "Jogo: mm_tr mm_ct mm_bots [N] mm_restart mm_god mm_noclip mm_tracantes")
	console_print(id, "Progresso: mm_loja mm_rank mm_nivel mm_conquistas mm_missoes mm_semanal")
	console_print(id, "           mm_patente mm_prestigio mm_historico mm_placar mm_torneio")
	console_print(id, "Outros: mm_heroi mm_crosshair mm_armas mm_replay mm_skins")
	console_print(id, "Pro: mm_pro mm_perfil [nome] mm_ataque mm_maestria mm_granadas mm_voltar mm_nota mm_backup mm_restaurar")
	console_print(id, "Em uma tecla: bind F5 mm_loja")
	return PLUGIN_HANDLED
}

run_command(id, const args[])
{
	for (new m = 0; m < M_COUNT; m++)
	{
		if (equali(args, ModeCmd[m])) { set_mode(m); return PLUGIN_HANDLED; }
	}
	if (equali(args, "/rank")) { show_rank(id); return PLUGIN_HANDLED; }
	if (equali(args, "/loja") || equali(args, "/shop")) { cmd_shop(id); return PLUGIN_HANDLED; }
	if (equali(args, "/conquistas")) { show_achievements(id); return PLUGIN_HANDLED; }
	if (equali(args, "/nivel")) { client_print_color(id, print_team_default, "^4[Nivel]^1 Nivel ^4%d^1 - XP ^4%d^1 (proximo nivel em %d XP) - pontos da loja: ^4%d", player_level(id), g_rk[id][RK_XP], XP_PER_LEVEL - g_rk[id][RK_XP] % XP_PER_LEVEL, g_points[id]); return PLUGIN_HANDLED; }
	if (equali(args, "/tracantes")) { g_on[F_TRACER] = g_on[F_TRACER] ? false : true; save_settings(); client_print_color(id, print_team_default, "^4[MegaMod]^1 Balas tracantes: %s", g_on[F_TRACER] ? "^4ON" : "^3OFF"); return PLUGIN_HANDLED; }
	if (equali(args, "/ajuda") || equali(args, "/help")) { show_help(id); return PLUGIN_HANDLED; }
	if (equali(args, "/tr") || equali(args, "/virarzumbi")) { force_team(id, CS_TEAM_T); return PLUGIN_HANDLED; }
	if (equali(args, "/ct") || equali(args, "/humano")) { force_team(id, CS_TEAM_CT); return PLUGIN_HANDLED; }
	if (equal(args, "/bots ", 6))
	{
		server_cmd("bot_quota %d", clamp(str_to_num(args[6]), 0, 31))
		return PLUGIN_HANDLED
	}
	return PLUGIN_CONTINUE
}

/* Auto-balancear: a troca de time do jogador sempre vale; depois os bots completam o outro lado.
   Roda no comeco de cada rodada e, nos modos em que se renasce, quando um bot morre. */
bool:balance_active()
{
	if (!g_on[F_BALANCE]) return false
	switch (g_mode) // nestes modos os times sao desiguais de proposito
	{
		case M_ZOMBIE, M_ONEVSALL, M_WAVES, M_AIMTRAIN, M_DEATHRUN, M_SURVIVAL, M_BR, M_PROPS: return false
	}
	return true
}

/* time com 2 ou mais jogadores de sobra (UNASSIGNED = equilibrado) */
CsTeams:bigger_team()
{
	new t, ct
	for (new id = 1; id <= 32; id++)
	{
		if (!is_user_connected(id)) continue
		if (cs_get_user_team(id) == CS_TEAM_T) t++
		else if (cs_get_user_team(id) == CS_TEAM_CT) ct++
	}
	return t - ct >= 2 ? CS_TEAM_T : ct - t >= 2 ? CS_TEAM_CT : CS_TEAM_UNASSIGNED
}

public balance_teams()
{
	if (!balance_active()) return
	new CsTeams:big, moved
	while (moved < 32 && (big = bigger_team()) != CS_TEAM_UNASSIGNED)
	{
		new list[32], n
		for (new id = 1; id <= 32; id++)
			if (is_user_connected(id) && is_user_bot(id) && cs_get_user_team(id) == big && !cs_get_user_vip(id) && !(is_user_alive(id) && user_has_weapon(id, CSW_C4))) list[n++] = id
		if (!n) break
		set_team_respawn(list[random(n)], big == CS_TEAM_T ? CS_TEAM_CT : CS_TEAM_T)
		moved++
	}
	if (moved) client_print_color(0, print_team_default, "^4[MegaMod]^1 Times equilibrados: ^4%d^1 bot(s) trocaram de lado.", moved)
}

/* o jogo so deixa trocar de time uma vez por rodada: libera sempre */
public cmd_chooseteam(id)
{
	if (is_user_connected(id)) set_ent_data(id, "CBasePlayer", "m_bTeamChanged", false)
	return PLUGIN_CONTINUE
}

/* troca de time direta (o menu M do jogo bloqueia em varias situacoes) */
force_team(id, CsTeams:team)
{
	cs_set_user_team(id, team)
	set_task(0.5, "force_respawn", id)
	client_print_color(id, print_team_default, "^4[MegaMod]^1 Voce agora e do time ^3%s", team == CS_TEAM_T ? "TR" : "CT")
}

public force_respawn(id)
{
	if (is_user_connected(id)) ExecuteHamB(Ham_CS_RoundRespawn, id)
}

reset_stats_all()
{
	arrayset(g_kills, 0, 33); arrayset(g_deaths, 0, 33); arrayset(g_hs, 0, 33)
	arrayset(g_shots, 0, 33); arrayset(g_hits, 0, 33); arrayset(g_streak, 0, 33); arrayset(g_gg, 0, 33)
}

/* ---------------- Zumbi: infeccao e sorteio ---------------- */

new Float:g_deathOrigin[33][3], bool:g_infected[33]

public do_infect(id)
{
	if (!is_user_connected(id) || is_user_alive(id) || g_mode != M_ZOMBIE) return
	// se nao sobrou humano vivo a rodada ja acabou: nao precisa infectar
	new players[32], n
	get_players(players, n, "ae", "CT")
	if (!n) return

	g_infected[id] = true
	cs_set_user_team(id, CS_TEAM_T)
	ExecuteHamB(Ham_CS_RoundRespawn, id)
	set_pev(id, pev_origin, g_deathOrigin[id])

	new name[32]; get_user_name(id, name, charsmax(name))
	set_dhudmessage(0, 255, 0, -1.0, 0.30, 0, 0.0, 2.0)
	show_dhudmessage(0, "%s foi INFECTADO!", name)
	client_cmd(0, "spk ^"vox/(p70) biohazard detected^"")
}

public ev_newround()
{
	if (g_clearWeps) { g_clearWeps = false; arrayset(g_savedWeps, 0, 33); } // partida reiniciada: comeca do zero
	// zera o placar de dano entre jogadores a cada rodada (usado no resumo da morte)
	for (new i = 0; i < 33; i++) { arrayset(g_dmgTo[i], 0, 33); arrayset(g_hitsTo[i], 0, 33); }
	if (balance_active()) set_task(0.3, "balance_teams")
	if (g_mode == M_ONEVSALL || g_mode == M_WAVES || g_mode == M_SURVIVAL) { set_task(0.3, "onevsall_teams"); return; }
	if (g_mode == M_AIMTRAIN) { set_task(0.3, "onevsall_teams"); ev_aim_round(); return; }
	if (g_mode == M_DEATHRUN) { set_task(0.3, "deathrun_teams"); return; }
	if (g_mode != M_ZOMBIE) { arrayset(g_infected, false, sizeof g_infected); return; }
	set_task(0.3, "zombie_teams")
}

/* 1 contra todos: humanos no CT, bots no TR */
public onevsall_teams()
{
	new players[32], n
	get_players(players, n)
	for (new i = 0; i < n; i++)
	{
		new CsTeams:t = cs_get_user_team(players[i])
		if (t != CS_TEAM_T && t != CS_TEAM_CT) continue
		set_team_respawn(players[i], is_user_bot(players[i]) ? CS_TEAM_T : CS_TEAM_CT)
	}
}

public zombie_teams()
{
	new players[32], n, list[32], cnt
	get_players(players, n)
	for (new i = 0; i < n; i++)
	{
		new CsTeams:t = cs_get_user_team(players[i])
		if (t == CS_TEAM_T || t == CS_TEAM_CT) list[cnt++] = players[i]
	}
	if (cnt < 2) { arrayset(g_infected, false, sizeof g_infected); return; }

	if (g_on[F_ZRANDOM])
	{
		// sorteia ~1 zumbi a cada 6 jogadores; o resto vira humano (CT)
		new zombies = max(1, cnt / 6), bool:isZ[33], names[128]
		for (new z = 0; z < zombies; z++)
		{
			new pick
			do { pick = list[random(cnt)]; } while (isZ[pick])
			isZ[pick] = true
			new nm[32]; get_user_name(pick, nm, charsmax(nm))
			if (names[0]) add(names, charsmax(names), ", ")
			add(names, charsmax(names), nm)
		}
		for (new i = 0; i < cnt; i++) set_team_respawn(list[i], isZ[list[i]] ? CS_TEAM_T : CS_TEAM_CT)

		set_dhudmessage(0, 255, 0, -1.0, 0.25, 0, 0.0, 4.0)
		show_dhudmessage(0, "PRIMEIRO ZUMBI: %s", names)
	}
	else
	{
		// times fixos: quem foi infectado na rodada anterior volta a ser humano
		for (new i = 0; i < cnt; i++)
			if (g_infected[list[i]]) set_team_respawn(list[i], CS_TEAM_CT)
	}
	arrayset(g_infected, false, sizeof g_infected)
}

set_team_respawn(id, CsTeams:team)
{
	if (cs_get_user_team(id) == team) return
	cs_set_user_team(id, team)
	if (is_user_alive(id)) ExecuteHamB(Ham_CS_RoundRespawn, id)
}

/* ---------------- Resumo da morte ---------------- */

death_summary(victim, killer)
{
	if (killer < 1 || killer > 32 || killer == victim || !is_user_connected(killer))
	{
		client_print_color(victim, print_team_default, "^4[Morte]^1 Voce morreu sozinho (queda, bomba ou suicidio).")
		return
	}
	new kname[32], wname[32], Float:vo[3], Float:ko[3]
	get_user_name(killer, kname, charsmax(kname))
	new wid = get_user_weapon(killer)
	if (wid) { get_weaponname(wid, wname, charsmax(wname)); replace(wname, charsmax(wname), "weapon_", ""); }
	pev(victim, pev_origin, vo); pev(killer, pev_origin, ko)
	new meters = floatround(get_distance_f(vo, ko) / 39.37)

	client_print_color(victim, killer, "^4[Morte]^1 Morto por ^3%s^1 com ^4%s^1 a ^4%d m^1. Ele ficou com ^4%d HP^1.",
		kname, wname, meters, is_user_alive(killer) ? get_user_health(killer) : 0)
	client_print_color(victim, killer, "^4[Morte]^1 Ele te acertou ^4%d^1x (^4%d^1 de dano). Voce acertou ele ^4%d^1x (^4%d^1 de dano).",
		g_hitsTo[killer][victim], g_dmgTo[killer][victim], g_hitsTo[victim][killer], g_dmgTo[victim][killer])
}

/* ---------------- Ranking ---------------- */

/* dono do jogo (servidor local): e sempre o jogador 1 e mantem o arquivo de sempre */
bool:is_host(id) { return id == 1 && !is_dedicated_server(); }

/* convidados de LAN: configs/megamod_jogadores/<id ou nome>.txt */
load_rank(id)
{
	arrayset(g_rk[id], 0, RK_COUNT)
	new dir[128]; get_configsdir(dir, charsmax(dir))
	if (is_host(id)) formatex(g_rankfile[id], 159, "%s/megamod_rank.txt", dir)
	else
	{
		new key[40]
		get_user_authid(id, key, charsmax(key))
		// sem Steam todo mundo pode ter o mesmo id: nesse caso vale o nome
		if (!key[0] || containi(key, "LAN") != -1 || containi(key, "PENDING") != -1 || containi(key, "UNKNOWN") != -1) get_user_name(id, key, charsmax(key))
		for (new i = 0; key[i]; i++) if (!isalnum(key[i])) key[i] = '_'
		formatex(g_rankfile[id], 159, "%s/megamod_jogadores", dir)
		if (!dir_exists(g_rankfile[id])) mkdir(g_rankfile[id])
		formatex(g_rankfile[id], 159, "%s/megamod_jogadores/%s.txt", dir, key)
	}
	new fp = fopen(g_rankfile[id], "rt")
	if (fp)
	{
		new line[256], tok[16]
		fgets(fp, line, charsmax(line))
		fclose(fp)
		trim(line)
		// campos separados por espaco; arquivos antigos com menos campos continuam validos
		for (new i = 0; i < RK_COUNT && line[0]; i++)
		{
			strtok2(line, tok, charsmax(tok), line, charsmax(line), ' ', TRIM_FULL)
			g_rk[id][i] = str_to_num(tok)
		}
	}
	publish_level(id)
}

save_rank(id)
{
	if (is_user_bot(id) || !g_rankfile[id][0]) return
	new fp = fopen(g_rankfile[id], "wt")
	if (!fp) return
	for (new i = 0; i < RK_COUNT; i++) fprintf(fp, "%d ", g_rk[id][i])
	fputs(fp, "^n")
	fclose(fp)
}

/* a cvar guarda o nivel do dono do jogo (usada para bots e chefoes) */
publish_level(id) { if (is_host(id)) set_cvar_num("mm_level", player_level(id)); }

public plugin_natives()
{
	register_native("mm_get_level", "nat_level")
	register_native("mm_player_file", "nat_player_file")
}

/* mm_player_file(id, sufixo, saida, tamanho): arquivo de progresso deste jogador para outros plugins */
public nat_player_file(plugin, params)
{
	new id = get_param(1), suffix[24], path[160]
	get_string(2, suffix, charsmax(suffix))
	if (id < 1 || id > 32 || !g_rankfile[id][0]) return 0
	if (is_host(id))
	{
		get_configsdir(path, charsmax(path))
		format(path, charsmax(path), "%s/megamod_%s.txt", path, suffix)
	}
	else
	{
		copy(path, charsmax(path), g_rankfile[id])
		path[strlen(path) - 4] = 0
		format(path, charsmax(path), "%s_%s.txt", path, suffix)
	}
	set_string(3, path, get_param(4))
	return 1
}
public nat_level(plugin, params)
{
	new id = get_param(1)
	return (id >= 1 && id <= 32) ? player_level(id) : 1
}

show_rank(id)
{
	new kd[16]
	formatex(kd, charsmax(kd), "%.2f", g_rk[id][RK_DEATHS] ? float(g_rk[id][RK_KILLS]) / float(g_rk[id][RK_DEATHS]) : float(g_rk[id][RK_KILLS]))
	new hsp = g_rk[id][RK_KILLS] ? g_rk[id][RK_HS] * 100 / g_rk[id][RK_KILLS] : 0
	client_print_color(id, print_team_default, "^4[Ranking]^1 Total: ^4%d^1 kills, ^4%d^1 mortes, K/D ^4%s^1, headshots ^4%d^1 (^4%d%%^1)",
		g_rk[id][RK_KILLS], g_rk[id][RK_DEATHS], kd, g_rk[id][RK_HS], hsp)
	client_print_color(id, print_team_default, "^4[Ranking]^1 Recordes: mais kills numa partida ^4%d^1, maior sequencia ^4%d^1",
		g_rk[id][RK_BESTKILLS], g_rk[id][RK_BESTSTREAK])
	if (!g_on[F_RANK]) client_print_color(id, print_team_default, "^4[Ranking]^1 (gravacao desligada no /menu > Tela)")
}

/* ---------------- Ajuda ---------------- */

show_help(id)
{
	client_print_color(id, print_team_default, "^4[MegaMod]^1 ^3/menu^1 abre tudo. Modos: ^3/normal /faca /awp /dm /gungame /zumbi /esconde /1vstodos")
	client_print_color(id, print_team_default, "^4[MegaMod]^1 Time: ^3/tr /ct^1  Outros: ^3/god /noclip /restart /bots N /rank")
}

/* ---------------- Nomes dos bots ---------------- */

load_botnames()
{
	new path[128]
	get_configsdir(path, charsmax(path))
	add(path, charsmax(path), "/megamod_bots.txt")
	if (!file_exists(path))
	{
		new fp = fopen(path, "wt")
		if (fp)
		{
			fputs(fp, "; Nomes e armas preferidas dos bots (MegaMod). Um por linha: Nome arma^n")
			fputs(fp, "; Armas: ak47 m4a1 awp deagle famas galil mp5navy p90 m3 xm1014 scout aug sg552 m249 (ou deixe vazio)^n")
			fputs(fp, "; Ligue em /menu > Bots > Nomes e armas dos bots. Vale para bots que entrarem depois.^n")
			static const defs[][] = { "Tubarao ak47", "Fantasma awp", "Trovao m4a1", "Lobo deagle", "Furacao p90",
				"Pantera famas", "Cobra scout", "Rocha m249", "Vespa mp5navy", "Falcao aug", "Raio galil", "Urso xm1014" }
			for (new i = 0; i < sizeof defs; i++) { fputs(fp, defs[i]); fputs(fp, "^n"); }
			fclose(fp)
		}
	}
	new fp = fopen(path, "rt")
	if (!fp) return
	new line[96], nm[32], wp[24]
	while (!feof(fp) && g_botCount < MAX_BOTNAMES)
	{
		fgets(fp, line, charsmax(line)); trim(line)
		if (!line[0] || line[0] == ';') continue
		wp[0] = 0
		parse(line, nm, charsmax(nm), wp, charsmax(wp))
		copy(g_botNames[g_botCount], 31, nm)
		if (wp[0]) formatex(g_botWeps[g_botCount], 23, "weapon_%s", wp)
		else g_botWeps[g_botCount][0] = 0
		g_botCount++
	}
	fclose(fp)
}

public name_bot(id)
{
	if (!is_user_connected(id) || !g_on[F_BOTNAMES] || !g_botCount) return
	new k = g_botNext++ % g_botCount
	set_user_info(id, "name", g_botNames[k])
	copy(g_botWeapon[id], 23, g_botWeps[k])
}

public client_putinserver(id)
{
	g_infected[id] = false
	g_savedWeps[id] = g_lifeNades[id] = 0
	g_points[id] = 0
	g_boostEnd[id] = g_ddEnd[id] = 0.0
	g_botWeapon[id][0] = 0
	g_frozen[id] = false
	g_lastKiller[id] = 0
	if (is_user_bot(id)) { arrayset(g_rk[id], 0, RK_COUNT); g_rankfile[id][0] = 0; set_task(0.5, "name_bot", id); }
	else load_rank(id)
	g_kills[id] = g_deaths[id] = g_hs[id] = g_shots[id] = g_hits[id] = g_streak[id] = g_gg[id] = 0
}

/* ---------------- Modos / spawn ---------------- */

public CS_OnBuyAttempt(id)
{
	if (g_mode != M_NORMAL && g_mode != M_ONEVSALL && g_mode != M_WAVES && g_mode != M_AIMTRAIN && g_mode != M_SURVIVAL) return PLUGIN_HANDLED
	return PLUGIN_CONTINUE
}

public fw_Spawn(id)
{
	if (!is_user_alive(id)) return
	g_streak[id] = 0
	g_lifeNades[id] = pev(id, pev_weapons) & NADE_BITS
	set_user_rendering(id)
	set_user_gravity(id, 1.0)
	g_zspeed[id] = 0.0
	unfreeze(id)
	apply_player_toggles(id)
	if (g_on[F_MONEY] && !is_user_bot(id)) cs_set_user_money(id, 16000)
	set_task(0.1, "give_mode_weapons", id)
}

give_full(id, const wname[])
{
	give_item(id, wname)
	new wid = get_weaponid(wname)
	if (wid && wid != CSW_KNIFE && wid != CSW_HEGRENADE) cs_set_user_bpammo(id, wid, 200)
}

/* ---- manter armas ao renascer ---- */

bool:respawn_active()
{
	if (g_mode == M_BR || g_mode == M_PROPS) return false // nestes modos morreu, saiu
	return g_on[F_RESPAWN] || g_mode == M_RANDOM || g_mode == M_GUNGAME || g_mode == M_AIMTRAIN || g_mode == M_PAINTBALL || g_mode == M_TEAMGG
}

bool:keep_active(id)
{
	if (!g_on[F_KEEPWEP]) return false
	if (g_mode == M_RANDOM) return !is_user_bot(id) // no Deathmatch os bots continuam sorteando
	return g_mode == M_AIMTRAIN || (g_mode == M_NORMAL && g_on[F_RESPAWN])
}

public ev_restarting() { g_clearWeps = true; }

/* granada usada durante a vida tambem volta no respawn */
public fw_NadeAdded(ent, id)
{
	if (id >= 1 && id <= 32 && pev_valid(ent)) g_lifeNades[id] |= 1 << cs_get_weapon_id(ent)
}

/* antes da morte: o jogador ainda esta com as armas na mao */
public fw_KilledPre(victim, attacker, shouldgib)
{
	if (!keep_active(victim)) return
	new weps = pev(victim, pev_weapons)
	if (weps & GUN_BITS) g_savedWeps[victim] = (weps & (GUN_BITS | NADE_BITS)) | g_lifeNades[victim]
}

/* devolve as armas da vida anterior; false = usar as armas normais do modo */
bool:restore_weapons(id)
{
	if (!keep_active(id)) { g_savedWeps[id] = 0; return false; }
	new saved = g_savedWeps[id], now = pev(id, pev_weapons)
	g_savedWeps[id] = 0
	// sobreviveu a rodada no Deathmatch: segue com o que tem
	if (!saved) return g_mode == M_RANDOM && (now & GUN_BITS & ~PISTOL_BITS) != 0

	strip_user_weapons(id); give_item(id, "weapon_knife")
	if (now & (1 << CSW_C4)) { give_item(id, "weapon_c4"); cs_set_user_plant(id, 1, 1); }
	new wname[32], primary
	for (new w = 1; w <= CSW_P90; w++)
	{
		if (!(saved & (1 << w)) || !get_weaponname(w, wname, charsmax(wname))) continue
		give_item(id, wname)
		cs_set_user_bpammo(id, w, MaxAmmo[w])
		if ((1 << w) & GUN_BITS & ~PISTOL_BITS) primary = w
	}
	if (primary) { get_weaponname(primary, wname, charsmax(wname)); engclient_cmd(id, wname); }
	if (g_mode == M_RANDOM) cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
	return true
}

public give_mode_weapons(id)
{
	if (!is_user_alive(id)) return
	if (!restore_weapons(id)) give_default_weapons(id)
	if (!is_user_bot(id) && respawn_active()) ready_to_shoot(id) // renasceu no meio da luta: ja pode atirar

	// bonus de vida por nivel (so humanos)
	if (!is_user_bot(id) && level_hp_bonus(id) > 0) set_user_health(id, get_user_health(id) + level_hp_bonus(id))
}

give_default_weapons(id)
{
	switch (g_mode)
	{
		case M_KNIFE:  { strip_user_weapons(id); give_item(id, "weapon_knife"); }
		case M_AWP:    { strip_user_weapons(id); give_item(id, "weapon_knife"); give_full(id, "weapon_awp"); }
		case M_RANDOM: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			give_full(id, RANDOM_PRIMARY[random(sizeof RANDOM_PRIMARY)]); give_full(id, "weapon_deagle")
			cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
		}
		case M_GUNGAME: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			if (!equal(GG_WEAPONS[g_gg[id]], "weapon_knife")) give_full(id, GG_WEAPONS[g_gg[id]])
		}
		case M_ZOMBIE: {
			if (cs_get_user_team(id) == CS_TEAM_T)
			{
				strip_user_weapons(id); give_item(id, "weapon_knife")
				new hp = 2500, Float:spd = 300.0, Float:grav = 1.0, r = 0, g = 255, b = 0
				if (g_on[F_ZCLASSES])
				{
					static const cname[][] = { "RAPIDO", "TANQUE", "SALTADOR" }
					new c = random(3)
					switch (c)
					{
						case 0: { hp = 1500; spd = 340.0; r = 255; g = 255; b = 0; }  // amarelo
						case 1: { hp = 5000; spd = 230.0; r = 255; g = 0;   b = 0; }  // vermelho
						case 2: { hp = 2000; spd = 290.0; grav = 0.5; r = 0; g = 120; b = 255; } // azul
					}
					client_print(id, print_center, "Voce e um zumbi %s", cname[c])
				}
				set_user_health(id, hp)
				set_user_gravity(id, grav)
				set_user_rendering(id, kRenderFxGlowShell, r, g, b, kRenderNormal, 16)
				g_zspeed[id] = spd
				set_user_maxspeed(id, spd)
			}
			else
			{
				give_full(id, "weapon_m4a1"); give_full(id, "weapon_deagle")
				cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
				if (g_on[F_ZFROST]) give_item(id, "weapon_hegrenade")
			}
		}
		case M_HNS: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			if (cs_get_user_team(id) == CS_TEAM_T) { give_item(id, "weapon_flashbang"); give_item(id, "weapon_smokegrenade"); }
		}
		case M_ONEVSALL: {
			if (!is_user_bot(id))
			{
				new players[32], bots
				get_players(players, bots, "de", "TERRORIST")
				set_user_health(id, 100 + 25 * bots)
				cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
				give_full(id, "weapon_m4a1"); give_full(id, "weapon_deagle")
				give_item(id, "weapon_hegrenade")
			}
		}
	}
	if (g_on[F_BOTNAMES] && is_user_bot(id) && g_botWeapon[id][0] && (g_mode == M_NORMAL || g_mode == M_ONEVSALL))
		give_full(id, g_botWeapon[id])

	switch (g_mode)
	{
		case M_WAVES: {
			if (is_user_bot(id)) wave_zombie(id)
			else
			{
				give_full(id, "weapon_m4a1"); give_full(id, "weapon_deagle")
				cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
				give_item(id, "weapon_hegrenade")
			}
		}
		case M_AIMTRAIN: {
			if (!is_user_bot(id)) { give_full(id, "weapon_ak47"); give_full(id, "weapon_deagle"); }
		}
		case M_SURVIVAL: {
			if (!is_user_bot(id))
			{
				give_full(id, "weapon_m4a1"); give_full(id, "weapon_deagle")
				cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
				give_item(id, "weapon_hegrenade"); give_item(id, "weapon_flashbang")
			}
		}
		case M_DEATHRUN: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			if (cs_get_user_team(id) == CS_TEAM_T) { g_zspeed[id] = 350.0; set_user_maxspeed(id, 350.0); }
		}
		case M_FURIEN: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			if (cs_get_user_team(id) == CS_TEAM_T)
			{
				// furien: quase invisivel, muito rapido, pula alto, so faca
				set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, 18)
				set_user_gravity(id, 0.45)
				g_zspeed[id] = 400.0; set_user_maxspeed(id, 400.0)
				give_item(id, "weapon_hegrenade")
			}
			else
			{
				give_full(id, "weapon_m4a1"); give_full(id, "weapon_deagle")
				cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
			}
		}
		case M_TEAMGG: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			new t = _:cs_get_user_team(id) - 1
			if (t == 0 || t == 1) { if (!equal(GG_WEAPONS[g_tgg[t]], "weapon_knife")) give_full(id, GG_WEAPONS[g_tgg[t]]); }
		}
		case M_BR: {
			// comeca quase sem nada: as armas estao espalhadas pelo mapa (megamod_modos)
			strip_user_weapons(id); give_item(id, "weapon_knife")
			give_item(id, "weapon_glock18"); cs_set_user_bpammo(id, CSW_GLOCK18, 40)
		}
		case M_PROPS: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			if (cs_get_user_team(id) == CS_TEAM_CT) { give_full(id, "weapon_mp5navy"); give_full(id, "weapon_deagle"); }
		}
		case M_PAINTBALL: {
			strip_user_weapons(id); give_item(id, "weapon_knife")
			give_full(id, "weapon_mp5navy")
		}
	}
}

public fw_ResetSpeed(id)
{
	if (!is_user_alive(id)) return
	if (g_zspeed[id] > 0.0) set_user_maxspeed(id, g_zspeed[id])
	if (g_boostEnd[id] > get_gametime()) set_user_maxspeed(id, 320.0)
	if (g_frozen[id]) set_user_maxspeed(id, 1.0)
}

/* ---- congelar (granada de gelo / esconde-esconde) ---- */

freeze(id, Float:secs, bool:blind)
{
	if (!is_user_alive(id)) return
	g_frozen[id] = true
	set_pev(id, pev_flags, pev(id, pev_flags) | FL_FROZEN)
	if (!blind) set_user_rendering(id, kRenderFxGlowShell, 0, 150, 255, kRenderNormal, 25)
	else
	{
		message_begin(MSG_ONE, get_user_msgid("ScreenFade"), _, id)
		write_short(1 << 12); write_short(floatround(secs * 4096.0)); write_short(0)
		write_byte(0); write_byte(0); write_byte(0); write_byte(255)
		message_end()
	}
	remove_task(id + 3000)
	set_task(secs, "task_unfreeze", id + 3000)
}

public task_unfreeze(tid)
{
	new id = tid - 3000
	unfreeze(id)
	if (is_user_alive(id) && g_mode == M_ZOMBIE && cs_get_user_team(id) == CS_TEAM_T)
		give_mode_glow(id)
}

give_mode_glow(id) { set_user_rendering(id, kRenderFxGlowShell, 0, 255, 0, kRenderNormal, 16); }

unfreeze(id)
{
	if (!g_frozen[id]) return
	g_frozen[id] = false
	remove_task(id + 3000)
	if (is_user_connected(id)) set_pev(id, pev_flags, pev(id, pev_flags) & ~FL_FROZEN)
}

public fw_Killed(victim, attacker, shouldgib)
{
	g_deaths[victim]++
	g_streak[victim] = 0
	unfreeze(victim)
	if (g_on[F_KILLINFO] && !is_user_bot(victim)) death_summary(victim, attacker)
	if (g_on[F_RANK] && !is_user_bot(victim)) { g_rk[victim][RK_DEATHS]++; save_rank(victim); }
	if (g_on[F_RANK] && attacker >= 1 && attacker <= 32 && attacker != victim && is_user_connected(attacker) && !is_user_bot(attacker))
	{
		g_rk[attacker][RK_KILLS]++
		if (get_pdata_int(victim, 75, 5) == HIT_HEAD) g_rk[attacker][RK_HS]++
		if (g_kills[attacker] + 1 > g_rk[attacker][RK_BESTKILLS]) g_rk[attacker][RK_BESTKILLS] = g_kills[attacker] + 1
		if (g_streak[attacker] + 1 > g_rk[attacker][RK_BESTSTREAK]) g_rk[attacker][RK_BESTSTREAK] = g_streak[attacker] + 1
		save_rank(attacker)
	}
	on_kill_extras(victim, attacker)

	// infeccao: humano (CT) morto por zumbi (TR) volta como zumbi no mesmo lugar
	if (g_mode == M_ZOMBIE && g_on[F_ZINFECT] && attacker != victim && attacker >= 1 && attacker <= 32
		&& is_user_connected(attacker) && cs_get_user_team(attacker) == CS_TEAM_T && cs_get_user_team(victim) == CS_TEAM_CT)
	{
		pev(victim, pev_origin, g_deathOrigin[victim])
		set_task(1.0, "do_infect", victim)
	}
	else if (respawn_active())
		set_task(1.5, "do_respawn", victim)

	if (attacker == victim || !is_user_connected(attacker) || attacker > 32) return

	g_kills[attacker]++
	g_streak[attacker]++

	if (g_mode == M_GUNGAME)
	{
		g_gg[attacker]++
		if (g_gg[attacker] >= sizeof GG_WEAPONS)
		{
			new name[32]; get_user_name(attacker, name, charsmax(name))
			client_print_color(0, attacker, "^4[Gun Game]^3 %s^1 venceu!", name)
			set_dhudmessage(255, 215, 0, -1.0, 0.3, 0, 0.0, 4.0)
			show_dhudmessage(0, "%s VENCEU O GUN GAME!", name)
			if (!is_user_bot(attacker)) unlock(attacker, A_GUNGAME)
			arrayset(g_gg, 0, sizeof g_gg)
			server_cmd("sv_restart 4")
		}
		else if (is_user_alive(attacker)) give_default_weapons(attacker)
	}
	if (g_mode == M_TEAMGG) team_gungame(attacker, victim)

	if (g_on[F_STREAK]) announce_streak(attacker)
}

/* Gun Game em time: cada 3 kills do time, todos passam para a proxima arma */
team_gungame(attacker, victim)
{
	new t = _:cs_get_user_team(attacker) - 1
	if (t < 0 || t > 1 || cs_get_user_team(attacker) == cs_get_user_team(victim)) return
	if (++g_tggK[t] < TGG_KILLS) return
	g_tggK[t] = 0
	new players[32], n; get_players(players, n)
	if (++g_tgg[t] >= sizeof GG_WEAPONS)
	{
		set_dhudmessage(255, 215, 0, -1.0, 0.3, 0, 0.0, 4.0)
		show_dhudmessage(0, "%s VENCERAM O GUN GAME!", t ? "CTs" : "TERRORISTAS")
		for (new i = 0; i < n; i++) if (!is_user_bot(players[i]) && _:cs_get_user_team(players[i]) - 1 == t) server_cmd("mm_addxp 200 %d", players[i])
		arrayset(g_tgg, 0, 2); arrayset(g_tggK, 0, 2)
		server_cmd("sv_restart 4")
		return
	}
	new w[32]; copy(w, charsmax(w), GG_WEAPONS[g_tgg[t]][7]); strtoupper(w)
	client_print(0, print_center, "%s subiram: %s (%d/%d)", t ? "CTs" : "TRs", w, g_tgg[t] + 1, sizeof GG_WEAPONS)
	for (new i = 0; i < n; i++) if (is_user_alive(players[i]) && _:cs_get_user_team(players[i]) - 1 == t) give_default_weapons(players[i])
}

set_wave(n) { g_wave = n; set_cvar_num("mm_wave", n); } // lida pelo megamod_modos (chefes)

public do_respawn(id)
{
	if (!is_user_connected(id) || is_user_alive(id)) return
	// com respawn a rodada quase nao acaba: o bot que morreu ja volta no time que esta menor
	if (is_user_connected(id) && !is_user_alive(id) && is_user_bot(id) && balance_active() && cs_get_user_team(id) == bigger_team())
		cs_set_user_team(id, cs_get_user_team(id) == CS_TEAM_T ? CS_TEAM_CT : CS_TEAM_T)
	new CsTeams:t = cs_get_user_team(id)
	if (t == CS_TEAM_T || t == CS_TEAM_CT) ExecuteHamB(Ham_CS_RoundRespawn, id)
}

announce_streak(id)
{
	static const msgs[][] = { "", "", "DOUBLE KILL!", "TRIPLE KILL!", "MULTI KILL!", "ULTRA KILL!", "MONSTER KILL!", "GODLIKE!" }
	new s = g_streak[id]
	if (s < 2) return
	new name[32]; get_user_name(id, name, charsmax(name))
	if (s > 7)
	{
		// sequencias longas: um anuncio por marco, para nao virar barulho
		static const marks[] = { 8, 9, 10, 12, 15, 20 }
		static const big[][] = { "UNSTOPPABLE!", "RAMPAGE!", "DOMINATING!", "HOLY SHIT!", "WICKED SICK!", "LUDICROUS KILL!" }
		for (new i = 0; i < sizeof marks; i++)
		{
			if (s != marks[i]) continue
			set_dhudmessage(255, 0, 80, -1.0, 0.25, 0, 0.0, 2.5)
			show_dhudmessage(0, "%s: %s (%d)", name, big[i], s)
			play_announce(S_UNSTOPPABLE + i)
		}
		return
	}
	new k = min(s, sizeof msgs - 1)
	set_dhudmessage(255, 80, 0, -1.0, 0.25, 0, 0.0, 2.0)
	show_dhudmessage(0, "%s: %s", name, msgs[k])
	play_announce(S_DOUBLE + k - 2)
}

public ev_roundstart()
{
	g_firstBlood = false
	if (g_on[F_STREAK]) play_announce(S_PREPARE)
	if (g_mode == M_HNS)
	{
		// esconde-esconde: CTs ficam cegos e parados 10 s enquanto os TRs se escondem
		new players[32], n
		get_players(players, n, "ae", "CT")
		for (new i = 0; i < n; i++) freeze(players[i], 10.0, true)
		set_dhudmessage(255, 255, 255, -1.0, 0.3, 0, 0.0, 3.0)
		show_dhudmessage(0, "TRs: ESCONDAM-SE! CTs procuram em 10 segundos")
	}
}

/* ---------------- Dano / tiros ---------------- */

public fw_TraceAttack(victim, attacker, Float:damage, Float:dir[3], tr, dmgbits)
{
	if (!g_on[F_HSONLY] || attacker < 1 || attacker > 32 || attacker == victim) return HAM_IGNORED
	if (get_tr2(tr, TR_iHitgroup) != HIT_HEAD) return HAM_SUPERCEDE
	return HAM_IGNORED
}

public fw_Shoot(ent)
{
	new id = get_pdata_cbase(ent, 41, 4)
	if (id < 1 || id > 32 || !is_user_connected(id) || !shot_fired(ent, id)) return
	if (!is_user_bot(id))
	{
		g_shots[id]++
		if (g_on[F_INFAMMO]) cs_set_weapon_ammo(ent, g_shotClip[id])
		if (g_on[F_SPRAY])
		{
			// marca brilhante onde o tiro bateu, por 5 s (so voce ve)
			new hit[3]; get_user_origin(id, hit, 4)
			message_begin(MSG_ONE_UNRELIABLE, SVC_TEMPENTITY, _, id)
			write_byte(TE_GLOWSPRITE)
			write_coord(hit[0]); write_coord(hit[1]); write_coord(hit[2])
			write_short(g_sprDot); write_byte(50); write_byte(1); write_byte(200)
			message_end()
		}
	}
	if (g_mode == M_PAINTBALL)
	{
		// mancha de tinta onde a bala bateu (cor do time)
		new hit[3]; get_user_origin(id, hit, 4)
		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_BLOODSPRITE)
		write_coord(hit[0]); write_coord(hit[1]); write_coord(hit[2])
		write_short(g_sprSpray); write_short(g_sprBlood)
		write_byte(cs_get_user_team(id) == CS_TEAM_T ? 247 : 208)
		write_byte(8)
		message_end()
	}
	if (!g_on[F_TRACER]) return

	// bala tracante: feixe luminoso da arma ate onde a bala bateu (cada tiro da rajada)
	new o1[3], o2[3]
	get_user_origin(id, o1, 1)
	get_user_origin(id, o2, 4) // ponto de impacto real do ultimo tiro (com recuo)
	new bool:tr = cs_get_user_team(id) == CS_TEAM_T
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_BEAMPOINTS)
	write_coord(o1[0]); write_coord(o1[1]); write_coord(o1[2] - 6)
	write_coord(o2[0]); write_coord(o2[1]); write_coord(o2[2])
	write_short(g_sprBeam)
	write_byte(0); write_byte(0)   // frame inicial, velocidade
	write_byte(2)                  // vida: 0,2 s
	write_byte(8)                  // largura
	write_byte(0)                  // sem tremido
	if (tr) { write_byte(255); write_byte(140); write_byte(20); }  // laranja (TR)
	else    { write_byte(60);  write_byte(160); write_byte(255); }  // azul (CT)
	write_byte(220)                // brilho
	write_byte(0)
	message_end()
	// faisca no ponto de impacto
	message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
	write_byte(TE_SPARKS)
	write_coord(o2[0]); write_coord(o2[1]); write_coord(o2[2])
	message_end()
}

public fw_TakeDamagePre(victim, inflictor, attacker, Float:dmg, bits)
{
	g_hpBefore[victim] = get_user_health(victim)
	if (attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker)) return HAM_IGNORED

	// esconde-esconde: quem se esconde (TR) nao causa dano
	if (g_mode == M_HNS && cs_get_user_team(attacker) == CS_TEAM_T) return HAM_SUPERCEDE

	// granada de gelo: HE de humano congela o zumbi por 3 s
	if (g_mode == M_ZOMBIE && g_on[F_ZFROST] && (bits & (1 << 24)) && cs_get_user_team(victim) == CS_TEAM_T)
	{
		freeze(victim, 3.0, false)
		return HAM_SUPERCEDE
	}

	// item da loja: dano dobrado
	if (g_ddEnd[attacker] > get_gametime())
	{
		SetHamParamFloat(4, dmg * 2.0)
		return HAM_HANDLED
	}
	return HAM_IGNORED
}

public fw_TakeDamagePost(victim, inflictor, attacker, Float:dmg, bits)
{
	if (attacker == victim || attacker < 1 || attacker > 32 || !is_user_connected(attacker)) return
	new hp = is_user_alive(victim) ? get_user_health(victim) : 0
	new damage = g_hpBefore[victim] - hp
	if (damage <= 0) return
	new hitplace = get_pdata_int(victim, 75, 5) // m_LastHitGroup
	on_damage(attacker, victim, damage, hitplace)
}

on_damage(attacker, victim, damage, hitplace)
{
	g_dmgTo[attacker][victim] += damage
	g_hitsTo[attacker][victim]++

	static const parts[][] = { "corpo", "cabeca", "peito", "barriga", "braco esq", "braco dir", "perna esq", "perna dir" }
	new part = (hitplace >= 0 && hitplace < sizeof parts) ? hitplace : 0

	if (!is_user_bot(attacker)) g_hits[attacker]++

	if (g_on[F_BLOOD])
	{
		new o[3]; get_user_origin(victim, o)
		o[2] += (hitplace == HIT_HEAD) ? 25 : 5
		message_begin(MSG_BROADCAST, SVC_TEMPENTITY)
		write_byte(TE_BLOODSPRITE)
		write_coord(o[0]); write_coord(o[1]); write_coord(o[2])
		write_short(g_sprSpray); write_short(g_sprBlood)
		write_byte(247); write_byte(min(10 + damage / 5, 25))
		message_end()
	}

	if (g_on[F_DMG] && !is_user_bot(attacker))
	{
		set_hudmessage(255, 200, 0, -1.0, 0.55, 0, 0.0, 1.2, 0.0, 0.2, -1)
		ShowSyncHudMsg(attacker, g_hudDmg, "-%d (%s) | restam %d HP", damage, parts[part], is_user_alive(victim) ? get_user_health(victim) : 0)
	}

	if ((g_on[F_DMG] || g_on[F_DIR]) && !is_user_bot(victim))
	{
		new aname[20], dirtxt[24]
		get_user_name(attacker, aname, charsmax(aname))
		if (g_on[F_DIR]) formatex(dirtxt, charsmax(dirtxt), " <- %s", damage_dir(victim, attacker))
		set_hudmessage(255, 60, 60, -1.0, 0.62, 0, 0.0, 1.2, 0.0, 0.2, -1)
		if (g_on[F_DMG])
			ShowSyncHudMsg(victim, g_hudRecv, "%s te acertou: -%d (%s)%s", aname, damage, parts[part], dirtxt)
		else
			ShowSyncHudMsg(victim, g_hudRecv, "Tiro vindo de%s", dirtxt[3])
	}
}

damage_dir(victim, attacker)
{
	new dir[12]
	new Float:vo[3], Float:ao[3], Float:ang[3]
	pev(victim, pev_origin, vo); pev(attacker, pev_origin, ao); pev(victim, pev_v_angle, ang)
	new Float:a = floatatan2(ao[1] - vo[1], ao[0] - vo[0], degrees) - ang[1]
	while (a > 180.0) a -= 360.0
	while (a < -180.0) a += 360.0
	if (floatabs(a) <= 45.0) copy(dir, charsmax(dir), "FRENTE")
	else if (floatabs(a) >= 135.0) copy(dir, charsmax(dir), "ATRAS")
	else if (a > 0.0) copy(dir, charsmax(dir), "ESQUERDA")
	else copy(dir, charsmax(dir), "DIREITA")
	return dir
}

public ev_death()
{
	new killer = read_data(1), victim = read_data(2), hs = read_data(3)
	if (killer < 1 || killer > 32 || killer == victim || !is_user_connected(killer)) return
	if (hs) g_hs[killer]++
	new vname[32], wname[24]
	read_data(4, wname, charsmax(wname))

	if (g_on[F_STREAK] && g_streak[killer] < 1) // DeathMsg vem antes do Killed: streak ainda nao somou este kill
	{
		new kname[32]; get_user_name(killer, kname, charsmax(kname))
		if (!g_firstBlood)
		{
			set_dhudmessage(255, 0, 0, -1.0, 0.25, 0, 0.0, 2.0)
			show_dhudmessage(0, "%s: FIRST BLOOD!", kname)
			play_announce(S_FIRSTBLOOD)
		}
		else if (!is_user_bot(killer) && g_lastKiller[killer] == victim)
		{
			set_dhudmessage(255, 160, 0, -1.0, 0.25, 0, 0.0, 1.5)
			show_dhudmessage(0, "%s: REVANCHE!", kname)
			play_announce(S_PAYBACK)
			g_lastKiller[killer] = 0
		}
		else if (equal(wname, "knife"))
		{
			set_dhudmessage(255, 120, 255, -1.0, 0.25, 0, 0.0, 2.0)
			show_dhudmessage(0, "%s: HUMILIATION!", kname)
			play_announce(S_HUMILIATION)
		}
		else if (hs)
		{
			set_dhudmessage(255, 255, 255, -1.0, 0.25, 0, 0.0, 1.5)
			show_dhudmessage(0, "%s: HEADSHOT!", kname)
			play_announce(S_HEADSHOT)
		}
	}
	g_firstBlood = true
	g_lastKiller[victim] = killer

	if (!g_on[F_CHAT] || is_user_bot(killer)) return
	get_user_name(victim, vname, charsmax(vname))
	client_print_color(killer, victim, "^4[+1]^1 Voce matou ^3%s^1 com ^4%s%s", vname, wname, hs ? "^1 (^4HEADSHOT^1)" : "")
}

/* ---------------- C4 ---------------- */

public ev_planted() { g_c4end = get_gametime() + get_cvar_float("mp_c4timer"); }
public ev_bombgone() { g_c4end = 0.0; }
public client_disconnected(id) { remove_task(id); }

/* ---------------- HUDs periodicos ---------------- */

public task_money()
{
	if (!g_on[F_MONEY]) return
	new players[32], n
	get_players(players, n, "ch")
	for (new i = 0; i < n; i++) cs_set_user_money(players[i], 16000, 0)
}

public task_info()
{
	if (!g_on[F_SPEEDO] && !g_on[F_STATS] && !g_on[F_C4]) return
	new players[32], n
	get_players(players, n, "ch")
	new Float:now = get_gametime()
	for (new i = 0; i < n; i++)
	{
		new id = players[i], text[256], len
		if (g_on[F_SPEEDO] && is_user_alive(id))
		{
			new Float:v[3]; pev(id, pev_velocity, v)
			len += formatex(text[len], charsmax(text) - len, "Velocidade: %d u/s^n", floatround(floatsqroot(v[0]*v[0] + v[1]*v[1])))
		}
		if (g_on[F_STATS])
		{
			new acc = g_shots[id] ? (g_hits[id] * 100 / g_shots[id]) : 0
			len += formatex(text[len], charsmax(text) - len, "K %d  D %d  HS %d  Precisao %d%%  Seq %d^n",
				g_kills[id], g_deaths[id], g_hs[id], acc, g_streak[id])
			if (g_mode == M_GUNGAME)
				len += formatex(text[len], charsmax(text) - len, "Gun Game: nivel %d/%d^n", g_gg[id] + 1, sizeof GG_WEAPONS)
			if (g_mode == M_TEAMGG)
				for (new t = 0; t < 2; t++) len += formatex(text[len], charsmax(text) - len, "%s: arma %d/%d (%d/%d kills)^n", t ? "CT" : "TR", g_tgg[t] + 1, sizeof GG_WEAPONS, g_tggK[t], TGG_KILLS)
			if (g_on[F_LEVELS] && !is_user_bot(id))
				len += formatex(text[len], charsmax(text) - len, "Nivel %d  XP %d/%d^n", player_level(id), g_rk[id][RK_XP] % XP_PER_LEVEL, XP_PER_LEVEL)
			if (g_on[F_SHOP])
				len += formatex(text[len], charsmax(text) - len, "Pontos: %d (/loja)^n", g_points[id])
			if (g_mode == M_WAVES)
				len += formatex(text[len], charsmax(text) - len, "ONDA %d  (recorde %d)^n", g_wave, g_rk[id][RK_WAVE])
			if (g_mode == M_SURVIVAL)
				len += formatex(text[len], charsmax(text) - len, "Sobrevivencia: rodada %d  (recorde %d)^n", g_surv + 1, g_rk[id][RK_SURV])
			if (g_mode == M_AIMTRAIN && g_aimStart > 0.0)
			{
				new Float:el = now - g_aimStart
				len += formatex(text[len], charsmax(text) - len, "Treino: %d kills em %d s  (%.1f s por kill)^n",
					g_aimKills, floatround(el), g_aimKills ? el / float(g_aimKills) : 0.0)
			}
		}
		if (g_on[F_C4] && g_c4end > now)
			len += formatex(text[len], charsmax(text) - len, "C4 EXPLODE EM: %d s^n", floatround(g_c4end - now, floatround_ceil))
		if (!len) continue
		set_hudmessage(200, 200, 255, 0.70, 0.80, 0, 0.0, 0.15, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hudInfo, text)
	}
}

public task_list()
{
	if (!g_on[F_HPLIST]) return
	new players[32], num
	get_players(players, num, "ch")
	for (new i = 0; i < num; i++)
	{
		new id = players[i]
		new CsTeams:myTeam = cs_get_user_team(id)
		if (myTeam != CS_TEAM_T && myTeam != CS_TEAM_CT) continue

		// esconde a lista enquanto algum menu estiver aberto (para nao cobrir o menu)
		new oldm, newm
		if (player_menu_info(id, oldm, newm) && (oldm > 0 || newm != -1))
		{
			ClearSyncHud(id, g_hudList)
			continue
		}

		new allies[512], enemies[512], name[15], line[48], all[32], n
		get_players(all, n)
		copy(allies, charsmax(allies), "ALIADOS^n")
		copy(enemies, charsmax(enemies), "INIMIGOS^n")
		for (new j = 0; j < n; j++)
		{
			new p = all[j]
			if (p == id) continue
			new CsTeams:t = cs_get_user_team(p)
			if (t != CS_TEAM_T && t != CS_TEAM_CT) continue
			get_user_name(p, name, charsmax(name))
			if (is_user_alive(p))
				formatex(line, charsmax(line), "%s  %d HP%s^n", name, get_user_health(p), (g_mode == M_ZOMBIE && t == CS_TEAM_T) ? " [Z]" : "")
			else
				formatex(line, charsmax(line), "%s  morto^n", name)
			if (t == myTeam) add(allies, charsmax(allies), line)
			else add(enemies, charsmax(enemies), line)
		}
		new text[1100]
		formatex(text, charsmax(text), "%s^n%s", allies, enemies)
		set_hudmessage(120, 220, 120, 0.72, 0.15, 0, 0.0, 0.6, 0.0, 0.0, -1) // lado direito
		ShowSyncHudMsg(id, g_hudList, text)
	}
}

/* ======================================================================
   PROGRESSO: loja com pontos, niveis/XP, conquistas, chat dos bots
   MODOS EXTRAS: ondas de zumbis, treino de mira, deathrun
   ====================================================================== */



player_level(id) { return min(1 + g_rk[id][RK_XP] / XP_PER_LEVEL, MAX_LEVEL); }

/* ---------- conquistas (bits em g_rk[RK_ACH]) ---------- */
new const AchName[A_COUNT][] = {
	"Primeiro sangue (1a kill)", "Mira boa (10 headshots)", "Cabecudo (100 headshots)", "Centenario (100 kills)",
	"Lenda (1000 kills)", "Imparavel (sequencia de 5)", "Maquina (sequencia de 10)", "Acougueiro (5 kills de faca)",
	"Sobrevivente (onda 5)", "Exterminador (onda 10)", "Mestre das armas (vencer o Gun Game)", "Veterano (nivel 10)", "Elite (nivel 25)"
}

unlock(id, a)
{
	if (!g_on[F_ACHIEV] || (g_rk[id][RK_ACH] & (1 << a))) return
	g_rk[id][RK_ACH] |= (1 << a)
	save_rank(id)
	set_dhudmessage(255, 215, 0, -1.0, 0.18, 0, 0.0, 4.0)
	show_dhudmessage(id, "CONQUISTA DESBLOQUEADA!^n%s", AchName[a])
	client_print_color(id, print_team_default, "^4[Conquista]^1 Desbloqueada: ^3%s", AchName[a])
	client_cmd(id, "spk ^"vox/(p110) bizwarn^"")
}

check_achievements(id)
{
	if (g_rk[id][RK_KILLS] >= 1) unlock(id, A_FIRST)
	if (g_rk[id][RK_HS] >= 10) unlock(id, A_HS10)
	if (g_rk[id][RK_HS] >= 100) unlock(id, A_HS100)
	if (g_rk[id][RK_KILLS] >= 100) unlock(id, A_K100)
	if (g_rk[id][RK_KILLS] >= 1000) unlock(id, A_K1000)
	if (g_streak[id] + 1 >= 5) unlock(id, A_STREAK5)
	if (g_streak[id] + 1 >= 10) unlock(id, A_STREAK10)
	if (g_rk[id][RK_KNIFE] >= 5) unlock(id, A_KNIFE5)
	if (player_level(id) >= 10) unlock(id, A_LVL10)
	if (player_level(id) >= 25) unlock(id, A_LVL25)
}

show_achievements(id)
{
	new got
	for (new a = 0; a < A_COUNT; a++) if (g_rk[id][RK_ACH] & (1 << a)) got++
	client_print_color(id, print_team_default, "^4[Conquistas]^1 %d de %d desbloqueadas (lista no console, tecla ~)", got, A_COUNT)
	console_print(id, "===== CONQUISTAS MegaMod =====")
	for (new a = 0; a < A_COUNT; a++)
		console_print(id, "[%s] %s", (g_rk[id][RK_ACH] & (1 << a)) ? "X" : " ", AchName[a])
	show_motd_list(id)
}

show_motd_list(id)
{
	new motd[1536], len
	len = formatex(motd, charsmax(motd), "<body style=^"background:#111;color:#eee;font-family:Arial^"><h2>Conquistas</h2>")
	for (new a = 0; a < A_COUNT; a++)
		len += formatex(motd[len], charsmax(motd) - len, "<p style=^"color:%s^">%s %s</p>",
			(g_rk[id][RK_ACH] & (1 << a)) ? "#7f7" : "#777", (g_rk[id][RK_ACH] & (1 << a)) ? "&#10004;" : "&#9744;", AchName[a])
	len += formatex(motd[len], charsmax(motd) - len, "<p>Nivel %d - XP %d</p></body>", player_level(id), g_rk[id][RK_XP])
	show_motd(id, motd, "Conquistas")
}

/* ---------- chamado em toda morte ---------- */
on_kill_extras(victim, attacker)
{
	if (attacker < 1 || attacker > 32 || attacker == victim || !is_user_connected(attacker)) return

	new bool:hs = get_pdata_int(victim, 75, 5) == HIT_HEAD
	new bool:knife = get_user_weapon(attacker) == CSW_KNIFE

	if (!is_user_bot(attacker))
	{
		if (g_on[F_SHOP])
		{
			new p = hs ? 2 : 1
			g_points[attacker] += p
			client_print(attacker, print_center, "+%d ponto%s (total %d) - /loja", p, p > 1 ? "s" : "", g_points[attacker])
		}
		if (knife) { g_rk[attacker][RK_KNIFE]++; save_rank(attacker); }
		if (g_on[F_LEVELS])
		{
			new old = player_level(attacker)
			g_rk[attacker][RK_XP] += 10 + (hs ? 5 : 0) + (knife ? 10 : 0)
			publish_level(attacker)
			save_rank(attacker)
			if (player_level(attacker) > old)
			{
				set_dhudmessage(0, 200, 255, -1.0, 0.22, 0, 0.0, 3.0)
				show_dhudmessage(attacker, "SUBIU DE NIVEL! Nivel %d^n(+%d de vida ao renascer)", player_level(attacker), level_hp_bonus(attacker))
				client_cmd(attacker, "spk ^"vox/(p120) level^"")
			}
		}
		check_achievements(attacker)
		if (g_mode == M_AIMTRAIN) g_aimKills++
	}

	if (g_on[F_BOTCHAT]) bot_talk(victim, attacker)
}

level_hp_bonus(id) { return g_on[F_LEVELS] ? min((player_level(id) - 1) * 2, 50) : 0; }

/* ---------- chat dos bots ---------- */
bot_talk(victim, attacker)
{
	static const taunts[][] = { "facil demais", "volta pro treino!", "essa foi limpa", "aprende a mirar kkk", "nem viu de onde veio",
		"gg ez", "mais um pra conta", "senta que hoje nao e teu dia" }
	static const whines[][] = { "que sorte hein", "lag!!", "ah nao, de novo", "tava recarregando...", "essa nao valeu",
		"aimbot?", "pqp", "vou me vingar" }
	if (is_user_bot(attacker) && !is_user_bot(victim) && random(100) < 45)
		set_task(random_float(0.8, 2.0), "bot_say_task", attacker, taunts[random(sizeof taunts)], 48)
	else if (is_user_bot(victim) && !is_user_bot(attacker) && random(100) < 35)
		set_task(random_float(1.0, 2.5), "bot_say_task", victim + 100, whines[random(sizeof whines)], 48)
}

public bot_say_task(const msg[], tid)
{
	new id = tid > 100 ? tid - 100 : tid
	if (is_user_connected(id) && is_user_bot(id)) engclient_cmd(id, "say", msg)
}

/* ---------- loja ---------- */
enum { SH_HP, SH_ARMOR, SH_SPEED, SH_GRAV, SH_NADES, SH_INVIS, SH_DD, SH_RESPAWN, SH_COUNT }
new const ShopName[SH_COUNT][] = { "+50 de vida", "Colete + capacete", "Velocidade extra (20 s)", "Gravidade baixa (20 s)",
	"Kit de granadas", "Quase invisivel (15 s)", "Dano dobrado (15 s)", "Renascer agora" }
new const ShopCost[SH_COUNT] = { 3, 2, 4, 3, 3, 6, 6, 5 }

public cmd_shop(id)
{
	if (!g_on[F_SHOP]) { client_print_color(id, print_team_default, "^4[Loja]^1 A loja esta desligada (/menu > Progresso)."); return PLUGIN_HANDLED; }
	new title[64]; formatex(title, charsmax(title), "\yLoja \w- voce tem \y%d pontos", g_points[id])
	new menu = menu_create(title, "shop_handler")
	new item[64], info[4]
	for (new i = 0; i < SH_COUNT; i++)
	{
		formatex(item, charsmax(item), "%s%s \y(%d)", g_points[id] >= ShopCost[i] ? "" : "\d", ShopName[i], ShopCost[i])
		num_to_str(i, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_setprop(menu, MPROP_PERPAGE, 0)
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE) // sem paginacao o Sair so aparece forcado
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
	return PLUGIN_HANDLED
}

public shop_handler(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[4], access, cb
	menu_item_getinfo(menu, item, access, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	new s = str_to_num(info)
	if (g_points[id] < ShopCost[s]) { client_print_color(id, print_team_default, "^4[Loja]^1 Pontos insuficientes (precisa de ^3%d^1). Ganhe matando: +1, headshot +2.", ShopCost[s]); return PLUGIN_HANDLED; }
	new bool:alive = bool:is_user_alive(id)
	if (s == SH_RESPAWN && (g_mode == M_BR || g_mode == M_PROPS)) { client_print_color(id, print_team_default, "^4[Loja]^1 Neste modo nao da para renascer."); return PLUGIN_HANDLED; }
	if (s == SH_RESPAWN ? alive : !alive) { client_print_color(id, print_team_default, "^4[Loja]^1 %s", alive ? "Voce ja esta vivo." : "So da para usar vivo."); return PLUGIN_HANDLED; }

	new Float:now = get_gametime()
	switch (s)
	{
		case SH_HP:      set_user_health(id, get_user_health(id) + 50)
		case SH_ARMOR:   cs_set_user_armor(id, 100, CS_ARMOR_VESTHELM)
		case SH_SPEED:   { g_boostEnd[id] = now + 20.0; set_user_maxspeed(id, 320.0); }
		case SH_GRAV:    { set_user_gravity(id, 0.45); remove_task(id + 4000); set_task(20.0, "reset_gravity", id + 4000); }
		case SH_NADES:   { give_item(id, "weapon_hegrenade"); give_item(id, "weapon_flashbang"); give_item(id, "weapon_smokegrenade"); }
		case SH_INVIS:   { set_user_rendering(id, kRenderFxNone, 0, 0, 0, kRenderTransAlpha, 25); remove_task(id + 5000); set_task(15.0, "reset_render", id + 5000); }
		case SH_DD:      g_ddEnd[id] = now + 15.0
		case SH_RESPAWN: ExecuteHamB(Ham_CS_RoundRespawn, id)
	}
	g_points[id] -= ShopCost[s]
	client_print_color(id, print_team_default, "^4[Loja]^1 Comprou ^3%s^1. Restam ^4%d^1 pontos.", ShopName[s], g_points[id])
	return PLUGIN_HANDLED
}

public reset_gravity(tid) { new id = tid - 4000; if (is_user_alive(id)) set_user_gravity(id, 1.0); }
public reset_render(tid)  { new id = tid - 5000; if (is_user_alive(id)) set_user_rendering(id); }

/* ---------- ondas de zumbis ---------- */
public ev_ctwin()
{
	if (g_mode != M_WAVES) return
	set_wave(g_wave + 1)
	new players[32], n; get_players(players, n, "ch")
	for (new i = 0; i < n; i++)
	{
		if (!is_user_bot(players[i]) && g_wave - 1 > g_rk[players[i]][RK_WAVE]) { g_rk[players[i]][RK_WAVE] = g_wave - 1; save_rank(players[i]); }
		if (g_wave - 1 >= 5) unlock(players[i], A_WAVE5)
		if (g_wave - 1 >= 10) unlock(players[i], A_WAVE10)
		if (g_on[F_SHOP]) g_points[players[i]] += 3
	}
	set_dhudmessage(0, 255, 0, -1.0, 0.25, 0, 0.0, 4.0)
	show_dhudmessage(0, "ONDA %d VENCIDA! (+3 pontos)^nProxima: ONDA %d", g_wave - 1, g_wave)
}

public ev_twin()
{
	if (g_mode != M_WAVES) return
	set_dhudmessage(255, 0, 0, -1.0, 0.25, 0, 0.0, 5.0)
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) show_dhudmessage(pl[i], "OS ZUMBIS VENCERAM NA ONDA %d^nRecorde: onda %d - recomecando da onda 1", g_wave, max(g_rk[pl[i]][RK_WAVE], g_wave - 1))
	set_wave(1)
}

wave_zombie(id)
{
	strip_user_weapons(id); give_item(id, "weapon_knife")
	set_user_health(id, 150 + 120 * g_wave)
	g_zspeed[id] = floatmin(250.0 + 8.0 * float(g_wave), 330.0)
	set_user_maxspeed(id, g_zspeed[id])
	set_user_rendering(id, kRenderFxGlowShell, 255, 0, 0, kRenderNormal, 16)
}

/* ---------- treino de mira ---------- */
public ev_aim_round() { g_aimStart = get_gametime(); g_aimKills = 0; }

/* ---------- deathrun ---------- */
public deathrun_teams()
{
	new players[32], n, list[32], cnt
	get_players(players, n)
	for (new i = 0; i < n; i++)
	{
		new CsTeams:t = cs_get_user_team(players[i])
		if (t == CS_TEAM_T || t == CS_TEAM_CT) list[cnt++] = players[i]
	}
	if (cnt < 2) return
	new pick = list[random(cnt)]
	for (new i = 0; i < cnt; i++) set_team_respawn(list[i], list[i] == pick ? CS_TEAM_T : CS_TEAM_CT)
	new nm[32]; get_user_name(pick, nm, charsmax(nm))
	set_dhudmessage(255, 120, 0, -1.0, 0.25, 0, 0.0, 4.0)
	show_dhudmessage(0, "%s controla as armadilhas!^nCTs: cheguem ao fim do mapa", nm)
}

/* ======================================================================
   API para os outros plugins (megamod_plus): dar XP e pontos
   ====================================================================== */
/* mm_addxp <n> [id] : sem id, vale para todos os humanos */
public srv_addxp()
{
	new a[16], b[8]; read_argv(1, a, charsmax(a)); read_argv(2, b, charsmax(b))
	new only = str_to_num(b)
	for (new id = 1; id <= 32; id++)
	{
		if ((only && id != only) || !is_user_connected(id) || is_user_bot(id)) continue
		new old = player_level(id)
		g_rk[id][RK_XP] = max(0, g_rk[id][RK_XP] + str_to_num(a))
		save_rank(id)
		publish_level(id)
		if (player_level(id) > old)
		{
			set_dhudmessage(0, 200, 255, -1.0, 0.22, 0, 0.0, 3.0)
			show_dhudmessage(id, "SUBIU DE NIVEL! Nivel %d", player_level(id))
		}
	}
}

public srv_save_all() { save_settings(); return PLUGIN_CONTINUE; }

/* perfis e backup trocam os arquivos: le tudo de novo */
public srv_reload_all()
{
	load_settings()
	for (new id = 1; id <= 32; id++) if (is_user_connected(id) && !is_user_bot(id)) load_rank(id)
	set_mode(g_userMode)
	return PLUGIN_CONTINUE
}

/* dificuldade adaptativa do Plus: guarda aqui para nao voltar ao valor antigo */
public srv_setdiff()
{
	new a[8]; read_argv(1, a, charsmax(a))
	g_diff = clamp(str_to_num(a), 0, 3)
	save_settings()
	server_cmd("bot_difficulty %d;bot_kick;bot_quota %d", g_diff, get_cvar_num("bot_quota"))
}

public srv_addpoints()
{
	new a[8], b[8]; read_argv(1, a, charsmax(a)); read_argv(2, b, charsmax(b))
	new id = str_to_num(a)
	if (id >= 1 && id <= 32) g_points[id] = max(0, g_points[id] + str_to_num(b))
}

/* ======================================================================
   SOBREVIVENCIA: voce (CT) sem respawn contra bots; cada rodada vencida
   adiciona 1 bot. Perdeu = recorde salvo e recomeca.
   ====================================================================== */

surv_start()
{
	g_surv = 0
	g_survBase = clamp(get_cvar_num("bot_quota"), 2, 10)
	server_cmd("bot_quota %d", g_survBase)
}

public ev_surv_ct()
{
	if (g_mode != M_SURVIVAL) return
	g_surv++
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) if (g_surv > g_rk[pl[i]][RK_SURV]) { g_rk[pl[i]][RK_SURV] = g_surv; save_rank(pl[i]); }
	server_cmd("bot_quota %d", min(g_survBase + g_surv, 25))
	set_dhudmessage(0, 255, 0, -1.0, 0.25, 0, 0.0, 4.0)
	show_dhudmessage(0, "RODADA %d SOBREVIVIDA!^nProxima rodada: +1 inimigo (%d)", g_surv, min(g_survBase + g_surv, 25))
	server_cmd("mm_addxp 20")
}

public ev_surv_t()
{
	if (g_mode != M_SURVIVAL) return
	set_dhudmessage(255, 0, 0, -1.0, 0.25, 0, 0.0, 5.0)
	new pl[32], n; get_players(pl, n, "ch")
	for (new i = 0; i < n; i++) show_dhudmessage(pl[i], "FIM! Voce sobreviveu %d rodadas^nRecorde: %d", g_surv, g_rk[pl[i]][RK_SURV])
	g_surv = 0
	server_cmd("bot_quota %d", g_survBase)
}

more_menu(id)
{
	new menu = menu_create("\yMais recursos", "more_h")
	menu_additem(menu, "Extras \d(gancho, jetpack, minas, herois, clima, mira)", "megamod_extras")
	menu_additem(menu, "Plus \d(missoes, chefao, eventos, armas especiais, placar)", "megamod_plus")
	menu_additem(menu, "Arena \d(dominacao, CTF, duelos, jailbreak, torneio, patentes)", "megamod_arena")
	menu_additem(menu, "Pro \d(perfis, sequencias, maestria, granadas, backup)", "megamod_pro")
	menu_additem(menu, "Skins \d(armas e personagem)", "megamod_skins")
	menu_setprop(menu, MPROP_EXITNAME, "Sair")
	menu_display(id, menu, 0)
}

public more_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); return PLUGIN_HANDLED; }
	new info[24], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	client_cmd(id, info)
	return PLUGIN_HANDLED
}
