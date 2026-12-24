/* MegaMod Skins - pinturas para todas as armas e para o personagem do dono do jogo.
   Nada e baixado: o plugin copia o modelo que ja esta no jogo, repinta a textura da arma
   (nunca as maos) e guarda em models/megamod. Os arquivos originais nao sao alterados.
   Tambem aceita skins prontas em models/megamod_packs/<nome>/v_<arma>.mdl.
   Abrir: /skins no chat. O jogo so carrega modelos ao abrir o mapa, por isso uma skin nova
   aparece depois de "Aplicar agora" (recarrega o mapa) ou na proxima troca de mapa. */
#include <amxmodx>
#include <amxmisc>
#include <cstrike>
#include <fakemeta>
#include <hamsandwich>

#define OWNER 1            // dono do jogo no servidor local
#define SLOT_CT 31
#define SLOT_TR 32
#define SLOTS 33
#define GEN_DIR "models/megamod"
#define PACK_DIR "models/megamod_packs"

enum { P_SOLID, P_CAMO, P_DIGITAL, P_TIGER, P_CARBON, P_GRID, P_VEINS, P_FADE, P_SPOTS }
enum _:Theme { t_key[20], t_name[28], t_pat, t_c0, t_c1, t_c2, t_c3 }
new const THEMES[][Theme] = {
	{ "ouro", "Ouro", P_SOLID, 0xFFC020, 0, 0, 0 },
	{ "prata", "Prata", P_SOLID, 0xD0D8E8, 0, 0, 0 },
	{ "rubi", "Rubi", P_SOLID, 0xE01030, 0, 0, 0 },
	{ "safira", "Safira", P_SOLID, 0x2058FF, 0, 0, 0 },
	{ "esmeralda", "Esmeralda", P_SOLID, 0x10C060, 0, 0, 0 },
	{ "rosa", "Rosa", P_SOLID, 0xFF60B0, 0, 0, 0 },
	{ "roxo", "Roxo", P_SOLID, 0x9030FF, 0, 0, 0 },
	{ "laranja", "Laranja", P_SOLID, 0xFF7010, 0, 0, 0 },
	{ "branco", "Branco neve", P_SOLID, 0xF4F8FF, 0, 0, 0 },
	{ "preto", "Preto fosco", P_SOLID, 0x303034, 0, 0, 0 },
	{ "carbono", "Fibra de carbono", P_CARBON, 0x202226, 0x44484E, 0x202226, 0x44484E },
	{ "floresta", "Camuflada floresta", P_CAMO, 0x2C3A1C, 0x55662C, 0x7A6A3C, 0x1A1E12 },
	{ "deserto", "Camuflada deserto", P_CAMO, 0xC8A870, 0x9A7848, 0xE4D0A0, 0x6A5030 },
	{ "urbano", "Camuflada urbana", P_CAMO, 0x8A8E94, 0x4A4E54, 0xC8CCD0, 0x24262A },
	{ "neve", "Camuflada neve", P_CAMO, 0xF0F4F8, 0xB8C4D0, 0xFFFFFF, 0x8090A0 },
	{ "galaxia", "Galaxia", P_CAMO, 0x180838, 0x5018A0, 0xC030C0, 0x1040C0 },
	{ "brasil", "Brasil", P_CAMO, 0x009C3B, 0xFFDF00, 0x009C3B, 0x002776 },
	{ "digiazul", "Digital azul", P_DIGITAL, 0x102040, 0x2050A0, 0x60A0E0, 0x081020 },
	{ "digivermelho", "Digital vermelha", P_DIGITAL, 0x300808, 0x901010, 0xE04030, 0x140404 },
	{ "digiverde", "Digital verde", P_DIGITAL, 0x203018, 0x486030, 0x88A050, 0x101808 },
	{ "tigre", "Tigre", P_TIGER, 0xF08818, 0x141008, 0xF08818, 0x141008 },
	{ "zebra", "Zebra", P_TIGER, 0xF4F4F4, 0x101010, 0xF4F4F4, 0x101010 },
	{ "onca", "Onca", P_SPOTS, 0xE0A850, 0x20140A, 0x9A6428, 0xE0A850 },
	{ "lava", "Lava", P_VEINS, 0x1C1010, 0xFF5000, 0xFFC020, 0x301008 },
	{ "gelo", "Gelo", P_VEINS, 0xA8D8F8, 0xFFFFFF, 0xFFFFFF, 0x70B0E8 },
	{ "toxico", "Toxico", P_VEINS, 0x101C10, 0x40FF20, 0xD0FF40, 0x183018 },
	{ "neon", "Neon", P_GRID, 0x18101C, 0xFF20C0, 0x20F0FF, 0x18101C },
	{ "circuito", "Circuito azul", P_GRID, 0x06101C, 0x00C8FF, 0x00C8FF, 0x06101C },
	{ "arcoiris", "Arco-iris", P_FADE, 0xFF2060, 0xFFB000, 0x20D060, 0x3060FF },
	{ "pordosol", "Por do sol", P_FADE, 0x5020A0, 0xD02880, 0xFF7030, 0xFFD040 }
}

new const BASES[][] = { "urban", "gsg9", "sas", "gign", "terror", "leet", "arctic", "guerilla" }

new g_sel[SLOTS][24]          // tema escolhido por arma ("" = original)
new g_live[SLOTS][24]         // tema que esta carregado neste mapa
new g_path[SLOTS][64]         // modelo carregado (viewmodel) ou nome do personagem
new g_base[2] = { 0, 4 }      // personagem base de cada time
new g_file[128], bool:g_worn
new g_slot[33], g_packs[16][24], g_packCount
new g_tile[128][128]

/* ---------------- arquivos ---------------- */

bool:weapon_file(w, out[], len)
{
	new n[32]
	if (w < 1 || w > 30 || w == 2 || w == CSW_C4 || !get_weaponname(w, n, charsmax(n))) return false
	if (w == CSW_MP5NAVY) copy(out, len, "v_mp5.mdl")
	else formatex(out, len, "v_%s.mdl", n[7])
	return true
}

theme_index(const key[]) { for (new i = 0; i < sizeof THEMES; i++) if (equal(THEMES[i][t_key], key)) return i; return -1; }

/* formato: "slot tema" por linha; personagens: "31 tema base" */
load_sel()
{
	get_configsdir(g_file, charsmax(g_file))
	add(g_file, charsmax(g_file), "/megamod_skins_save.txt")
	for (new i = 0; i < SLOTS; i++) g_sel[i][0] = 0
	new fp = fopen(g_file, "rt")
	if (!fp) return
	new line[64], a[8], b[24], c[8]
	while (fgets(fp, line, charsmax(line)))
	{
		a[0] = b[0] = c[0] = 0
		parse(line, a, charsmax(a), b, charsmax(b), c, charsmax(c))
		new s = str_to_num(a)
		if (s < 1 || s >= SLOTS || !safe_key(b)) continue
		if (!equal(b, "-")) copy(g_sel[s], 23, b)
		if (s >= SLOT_CT && c[0]) g_base[s - SLOT_CT] = clamp(str_to_num(c), 0, sizeof BASES - 1)
	}
	fclose(fp)
}

save_sel()
{
	new fp = fopen(g_file, "wt")
	if (!fp) return
	for (new s = 1; s < SLOTS; s++)
	{
		if (s >= SLOT_CT) fprintf(fp, "%d %s %d^n", s, g_sel[s][0] ? g_sel[s] : "-", g_base[s - SLOT_CT])
		else if (g_sel[s][0]) fprintf(fp, "%d %s^n", s, g_sel[s])
	}
	fclose(fp)
}

/* o nome vira parte de um caminho: so letras, numeros, _ e - */
bool:safe_key(const k[])
{
	if (!k[0]) return false
	for (new i = 0; k[i]; i++) if (!isalnum(k[i]) && k[i] != '_' && k[i] != '-') return false
	return true
}

load_packs()
{
	new d[64], f[64]; copy(d, charsmax(d), PACK_DIR)
	new dh = open_dir(d, f, charsmax(f))
	if (!dh) return
	do { if (strlen(f) < 20 && safe_key(f) && theme_index(f) < 0 && g_packCount < sizeof g_packs) copy(g_packs[g_packCount++], 23, f); }
	while (next_file(dh, f, charsmax(f)))
	close_dir(dh)
}

/* ---------------- carregar no inicio do mapa ---------------- */

public plugin_precache()
{
	load_sel()
	load_packs()
	new vf[40], src[96], dst[96]
	for (new w = 1; w <= 30; w++)
	{
		if (!g_sel[w][0] || !weapon_file(w, vf, charsmax(vf))) continue
		formatex(src, charsmax(src), "models/%s", vf)
		new t = theme_index(g_sel[w])
		if (t >= 0)
		{
			formatex(dst, charsmax(dst), "%s/%s_%s", GEN_DIR, g_sel[w], vf)
			if (!paint_model(src, dst, t)) continue
		}
		else
		{
			formatex(dst, charsmax(dst), "%s/%s/%s", PACK_DIR, g_sel[w], vf)
			if (!file_exists(dst)) continue // este pacote nao tem esta arma
		}
		precache_model(dst)
		copy(g_path[w], 63, dst); copy(g_live[w], 23, g_sel[w])
	}
	for (new s = SLOT_CT; s <= SLOT_TR; s++)
	{
		new b = g_base[s - SLOT_CT], t = theme_index(g_sel[s]), name[40]
		if (t < 0) continue
		formatex(name, charsmax(name), "mm_%s_%s", g_sel[s], BASES[b])
		formatex(src, charsmax(src), "models/player/%s/%s.mdl", BASES[b], BASES[b])
		formatex(dst, charsmax(dst), "models/player/%s", name)
		if (!dir_exists(dst)) mkdir(dst)
		formatex(dst, charsmax(dst), "models/player/%s/%s.mdl", name, name)
		if (!paint_model(src, dst, t)) continue
		precache_model(dst)
		copy(g_path[s], 63, name); live_key(s, g_live[s], 23)
	}
	clean_old()
}

/* personagem: o que esta carregado depende do tema e da base */
live_key(s, out[], len) { formatex(out, len, "%s:%d", g_sel[s], g_base[s - SLOT_CT]); }

bool:is_live(s)
{
	if (s < SLOT_CT) return bool:equal(g_sel[s], g_live[s])
	new k[24]; if (g_sel[s][0]) live_key(s, k, charsmax(k))
	return bool:equal(k, g_live[s])
}

/* apaga pinturas geradas que nao estao mais em uso, para nao encher o disco */
clean_old()
{
	new d[64], f[64], p[128], files[64][64], n
	copy(d, charsmax(d), GEN_DIR)
	new dh = open_dir(d, f, charsmax(f))
	if (dh)
	{
		do
		{
			new l = strlen(f)
			if (l < 5 || !equali(f[l - 4], ".mdl") || n >= sizeof files) continue
			formatex(p, charsmax(p), "%s/%s", GEN_DIR, f)
			new bool:used
			for (new w = 1; w <= 30; w++)
			{
				if (!g_path[w][0]) continue
				new tp[64]; copy(tp, charsmax(tp), g_path[w]); tp[strlen(tp) - 4] = 0; add(tp, charsmax(tp), "T.mdl")
				if (equali(p, g_path[w]) || equali(p, tp)) used = true
			}
			if (!used) copy(files[n++], 63, f)
		}
		while (next_file(dh, f, charsmax(f)))
		close_dir(dh)
		for (new i = 0; i < n; i++) { formatex(p, charsmax(p), "%s/%s", GEN_DIR, files[i]); delete_file(p); }
	}
	new name[40]
	for (new t = 0; t < sizeof THEMES; t++) for (new b = 0; b < sizeof BASES; b++)
	{
		formatex(name, charsmax(name), "mm_%s_%s", THEMES[t][t_key], BASES[b])
		if (equal(name, g_path[SLOT_CT]) || equal(name, g_path[SLOT_TR])) continue
		formatex(p, charsmax(p), "models/player/%s", name)
		if (!dir_exists(p)) continue
		formatex(p, charsmax(p), "models/player/%s/%s.mdl", name, name); delete_file(p)
		formatex(p, charsmax(p), "models/player/%s/%sT.mdl", name, name); delete_file(p)
		formatex(p, charsmax(p), "models/player/%s", name); rmdir(p)
	}
}

/* ---------------- pintura ---------------- */

/* copia src para dst e repinta as texturas. Se ja existir uma copia pronta, reaproveita. */
bool:paint_model(const src[], const dst[], theme)
{
	if (!file_exists(src)) return false
	if (file_exists(dst) && file_size(dst) == file_size(src)) return true
	if (!dir_exists(GEN_DIR)) mkdir(GEN_DIR)

	// modelos que guardam as texturas em um segundo arquivo (<nome>T.mdl)
	new srcT[100], dstT[100]
	copy(srcT, charsmax(srcT), src); srcT[strlen(srcT) - 4] = 0; add(srcT, charsmax(srcT), "T.mdl")
	copy(dstT, charsmax(dstT), dst); dstT[strlen(dstT) - 4] = 0; add(dstT, charsmax(dstT), "T.mdl")

	make_tile(theme)
	if (texture_count(src) == 0)
	{
		if (!file_exists(srcT) || !copy_file(srcT, dstT) || !paint_file(dstT, theme)) return false
	}
	// pinta com outro nome e so depois troca: se o jogo fechar no meio, nao fica um modelo pela metade
	new tmp[100]; formatex(tmp, charsmax(tmp), "%s.tmp", dst)
	if (!copy_file(src, tmp)) return false
	if (texture_count(src) > 0 && !paint_file(tmp, theme)) { delete_file(tmp); return false; }
	if (file_exists(dst)) delete_file(dst)
	return bool:rename_file(tmp, dst, 1)
}

bool:copy_file(const src[], const dst[])
{
	new a = fopen(src, "rb")
	if (!a) return false
	new b = fopen(dst, "wb")
	if (!b) { fclose(a); return false; }
	static buf[4096]
	new n
	while ((n = fread_blocks(a, buf, sizeof buf, BLOCK_CHAR)) > 0) fwrite_blocks(b, buf, n, BLOCK_CHAR)
	fclose(a); fclose(b)
	return true
}

/* -1 = nao e um modelo valido */
texture_count(const f[])
{
	new fp = fopen(f, "rb"), id, n
	if (!fp) return -1
	fread(fp, id, BLOCK_INT)
	fseek(fp, 180, SEEK_SET); fread(fp, n, BLOCK_INT)
	fclose(fp)
	return (id == 0x54534449 && n >= 0 && n <= 64) ? n : -1 // "IDST"
}

/* maos, luvas, rostos, vidros e capsulas ficam como sao */
bool:keep_texture(const n[])
{
	static const skip[][] = { "glove", "sleeve", "hand", "arms", "finger", "skin", "view_", "kt-new", "harley", "quinn", "emmas", "stone",
		"glass", "shell", "head", "face", "visor", "lens" }
	for (new i = 0; i < sizeof skip; i++) if (containi(n, skip[i]) != -1) return true
	return false
}

bool:paint_file(const f[], theme)
{
	new cnt = texture_count(f)
	if (cnt <= 0) return false
	new fp = fopen(f, "r+b")
	if (!fp) return false
	new tix; fseek(fp, 184, SEEK_SET); fread(fp, tix, BLOCK_INT)
	new name[64], flags, w, h, ix
	for (new i = 0; i < cnt; i++)
	{
		fseek(fp, tix + 80 * i, SEEK_SET)
		fread_blocks(fp, name, 64, BLOCK_CHAR); name[63] = 0
		fread(fp, flags, BLOCK_INT); fread(fp, w, BLOCK_INT); fread(fp, h, BLOCK_INT); fread(fp, ix, BLOCK_INT)
		if (w < 1 || h < 1 || w > 2048 || h > 2048 || ix <= 0 || keep_texture(name)) continue
		paint_texture(fp, ix, w, h, (flags & 64) != 0, theme)
	}
	fclose(fp)
	return true
}

/* A textura tem 256 cores. Vira 4 cores do tema x 64 tons: o tom vem do desenho original
   (parafusos, sombras e ranhuras continuam la) e a cor vem do padrao do tema. */
paint_texture(fp, ix, w, h, bool:masked, theme)
{
	static pal[768], row[2048], lum[256], hist[256], map[256]
	new palpos = ix + w * h
	fseek(fp, palpos, SEEK_SET)
	if (fread_blocks(fp, pal, 768, BLOCK_CHAR) != 768) return
	for (new i = 0; i < 256; i++) { lum[i] = ((pal[i * 3] & 0xFF) * 30 + (pal[i * 3 + 1] & 0xFF) * 59 + (pal[i * 3 + 2] & 0xFF) * 11) / 100; hist[i] = 0; }

	// contraste: usa a faixa de brilho que a textura realmente tem (ignora os 3% extremos)
	fseek(fp, ix, SEEK_SET)
	for (new y = 0; y < h; y++) { fread_blocks(fp, row, w, BLOCK_CHAR); for (new x = 0; x < w; x++) hist[lum[row[x] & 0xFF]]++; }
	new total = w * h, acc, lo, hi = 255
	for (new i = 0; i < 256; i++) { acc += hist[i]; if (acc * 100 / total >= 3) { lo = i; break; } }
	acc = 0
	for (new i = 255; i >= 0; i--) { acc += hist[i]; if (acc * 100 / total >= 3) { hi = i; break; } }
	if (hi < lo + 24) hi = lo + 24
	for (new i = 0; i < 256; i++) map[i] = clamp((lum[i] - lo) * 63 / (hi - lo), 0, 63)

	for (new y = 0; y < h; y++)
	{
		fseek(fp, ix + y * w, SEEK_SET)
		fread_blocks(fp, row, w, BLOCK_CHAR)
		new ty = (y * 256 / h) & 127
		for (new x = 0; x < w; x++)
		{
			new p = row[x] & 0xFF
			if (masked && p == 255) { row[x] = 255; continue; } // transparente
			p = g_tile[ty][(x * 256 / w) & 127] * 64 + map[p]
			row[x] = (masked && p == 255) ? 254 : p
		}
		fseek(fp, ix + y * w, SEEK_SET)
		fwrite_blocks(fp, row, w, BLOCK_CHAR)
	}

	for (new z = 0; z < 4; z++)
	{
		new c = THEMES[theme][t_c0 + z]
		if (THEMES[theme][t_pat] == P_SOLID) c = THEMES[theme][t_c0]
		for (new s = 0; s < 64; s++)
		{
			new i = (z * 64 + s) * 3
			if (masked && z == 3 && s == 63) continue
			for (new k = 0; k < 3; k++) pal[i + k] = shade((c >> (16 - 8 * k)) & 0xFF, s)
		}
	}
	fseek(fp, palpos, SEEK_SET)
	fwrite_blocks(fp, pal, 768, BLOCK_CHAR)
}

/* tom 0-63: escuro -> cor cheia (44) -> brilho perto do branco */
shade(c, s)
{
	if (s <= 44) return c * (22 + s * 78 / 44) / 100
	return min(c + (255 - c) * (s - 44) / 30, 255)
}

/* ---- desenho do padrao: 128x128 que se repete sem emenda ---- */

new g_lat[2][16][16]

noise(u, v)
{
	return (2 * octave(0, u, v, 16, 8) + octave(1, u, v, 8, 16)) / 3
}

octave(o, u, v, cell, n)
{
	new x = u / cell, y = v / cell, fx = u % cell, fy = v % cell
	new x2 = (x + 1) % n, y2 = (y + 1) % n
	new a = g_lat[o][y][x] * (cell - fx) + g_lat[o][y][x2] * fx
	new b = g_lat[o][y2][x] * (cell - fx) + g_lat[o][y2][x2] * fx
	return (a * (cell - fy) + b * fy) / (cell * cell)
}

make_tile(theme)
{
	new seed = 7919 + theme * 104729, pat = THEMES[theme][t_pat]
	for (new o = 0; o < 2; o++) for (new y = 0; y < 16; y++) for (new x = 0; x < 16; x++)
	{
		seed = (seed * 1103515245 + 12345) & 0x7FFFFFFF
		g_lat[o][y][x] = (seed >> 16) & 255
	}
	for (new v = 0; v < 128; v++) for (new u = 0; u < 128; u++)
	{
		new z, n
		switch (pat)
		{
			case P_CAMO:    { n = noise(u, v); z = n < 104 ? 3 : n < 128 ? 0 : n < 152 ? 1 : 2; }
			case P_DIGITAL: { n = noise(u & ~3, v & ~3); z = n < 104 ? 3 : n < 128 ? 0 : n < 152 ? 1 : 2; }
			case P_TIGER:   { n = (v * 4 + u + noise(u, v)) & 63; z = n < 22 ? 1 : 0; }
			case P_CARBON:  z = ((u >> 2) + (v >> 2)) & 1
			case P_GRID:    z = ((u & 31) < 2) ? 1 : ((v & 31) < 2) ? 2 : 0
			case P_VEINS:   { n = abs(noise(u, v) - 128); z = n < 4 ? 2 : n < 10 ? 1 : n > 40 ? 3 : 0; }
			case P_FADE:    { n = u + noise(u, v) / 16; z = (n / 32) & 3; }
			case P_SPOTS:   { n = octave(1, u, v, 8, 16); z = n > 196 ? 2 : n > 160 ? 1 : 0; }
		}
		g_tile[v][u] = z
	}
}

/* ---------------- em jogo ---------------- */

public plugin_init()
{
	register_plugin("MegaMod Skins", "1.0", "local")
	register_clcmd("megamod_skins", "cmd_menu")
	register_clcmd("say /skins", "cmd_menu"); register_clcmd("mm_skins", "cmd_menu")
	register_clcmd("say /resetskins", "cmd_reset"); register_clcmd("mm_resetskins", "cmd_reset")
	register_srvcmd("mm_reload_all", "srv_reload_all")
	new n[32], vf[40]
	for (new w = 1; w <= 30; w++) if (weapon_file(w, vf, charsmax(vf)) && get_weaponname(w, n, charsmax(n))) RegisterHam(Ham_Item_Deploy, n, "fw_Deploy", 1)
	RegisterHam(Ham_Spawn, "player", "fw_Spawn", 1)
}

public srv_reload_all() { load_sel(); return PLUGIN_CONTINUE; }

public fw_Deploy(ent)
{
	if (!pev_valid(ent)) return
	new id = get_pdata_cbase(ent, 41, 4)
	if (id == OWNER && is_user_alive(id) && !is_user_bot(id)) wear_weapon(id, cs_get_weapon_id(ent))
}

/* troca so o modelo padrao da arma (com escudo na mao, por exemplo, o jogo usa outro) */
wear_weapon(id, w)
{
	new vf[40], cur[64], orig[64]
	if (!weapon_file(w, vf, charsmax(vf))) return
	formatex(orig, charsmax(orig), "models/%s", vf)
	pev(id, pev_viewmodel2, cur, charsmax(cur))
	if (!equal(cur, orig) && !(g_path[w][0] && equal(cur, g_path[w]))) return
	if (!g_sel[w][0]) set_pev(id, pev_viewmodel2, orig)
	else if (g_path[w][0]) set_pev(id, pev_viewmodel2, g_path[w])
}

public fw_Spawn(id) { if (id == OWNER && is_user_alive(id) && !is_user_bot(id)) set_task(0.4, "wear_body", id); }

public wear_body(id)
{
	if (!is_user_alive(id)) return
	new CsTeams:t = cs_get_user_team(id)
	if (t != CS_TEAM_T && t != CS_TEAM_CT) return
	new s = t == CS_TEAM_CT ? SLOT_CT : SLOT_TR
	if (g_sel[s][0] && g_path[s][0]) { cs_set_user_model(id, g_path[s]); g_worn = true; }
	else if (g_worn) { cs_reset_user_model(id); g_worn = false; }
}

/* ---------------- menus ---------------- */

bool:only_owner(id)
{
	if (id == OWNER) return true
	client_print_color(id, print_team_default, "^4[Skins]^1 As skins sao so do dono do jogo.")
	return false
}

public cmd_menu(id)
{
	if (!only_owner(id)) return PLUGIN_HANDLED
	new used, pend
	for (new s = 1; s < SLOTS; s++) { if (g_sel[s][0]) used++; if (g_sel[s][0] && !is_live(s)) pend++; }
	new title[96]; formatex(title, charsmax(title), "\ySkins \w- so para voce^n\d%d em uso%s", used, pend ? ", falta aplicar" : "")
	new menu = menu_create(title, "menu_h")
	menu_additem(menu, "Pintar TODAS as armas de uma vez", "a")
	menu_additem(menu, "Escolher arma por arma", "w")
	new item[80]
	formatex(item, charsmax(item), "Personagem CT \d(%s)", g_sel[SLOT_CT][0] ? g_sel[SLOT_CT] : "original"); menu_additem(menu, item, "c")
	formatex(item, charsmax(item), "Personagem TR \d(%s)", g_sel[SLOT_TR][0] ? g_sel[SLOT_TR] : "original"); menu_additem(menu, item, "t")
	menu_additem(menu, "Me surpreenda \d(uma pintura diferente em cada arma)", "r")
	formatex(item, charsmax(item), "%sAplicar agora \d(recarrega o mapa)", pend ? "\y" : "\d"); menu_additem(menu, item, "g")
	menu_additem(menu, "\rRESET TOTAL \d(tudo volta ao original)", "x")
	menu_setprop(menu, MPROP_PERPAGE, 0)
	menu_setprop(menu, MPROP_EXIT, MEXIT_FORCE)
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
	switch (info[0])
	{
		case 'a': theme_menu(id, 0)
		case 'w': weapon_menu(id)
		case 'c': theme_menu(id, SLOT_CT)
		case 't': theme_menu(id, SLOT_TR)
		case 'r':
		{
			new vf[40]
			for (new w = 1; w <= 30; w++) if (weapon_file(w, vf, charsmax(vf))) copy(g_sel[w], 23, THEMES[random(sizeof THEMES)][t_key])
			picked(id)
			cmd_menu(id)
		}
		case 'g': apply_now(id)
		case 'x': cmd_reset(id)
	}
	return PLUGIN_HANDLED
}

weapon_menu(id, page = 0)
{
	new menu = menu_create("\yQual arma?", "weapon_h")
	new vf[40], n[32], item[64], info[4]
	for (new w = 1; w <= 30; w++)
	{
		if (!weapon_file(w, vf, charsmax(vf)) || !get_weaponname(w, n, charsmax(n))) continue
		strtoupper(n)
		formatex(item, charsmax(item), "%s \d(%s)", n[7], g_sel[w][0] ? g_sel[w] : "original")
		num_to_str(w, info, charsmax(info))
		menu_additem(menu, item, info)
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, page)
}

public weapon_h(id, menu, item)
{
	if (item == MENU_EXIT) { menu_destroy(menu); cmd_menu(id); return PLUGIN_HANDLED; }
	new info[4], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	theme_menu(id, str_to_num(info))
	return PLUGIN_HANDLED
}

/* slot 0 = todas as armas */
theme_menu(id, slot, page = 0)
{
	g_slot[id] = slot
	new title[64], n[32]
	if (!slot) copy(title, charsmax(title), "\yPintura para TODAS as armas")
	else if (slot >= SLOT_CT) formatex(title, charsmax(title), "\yPersonagem %s", slot == SLOT_CT ? "CT" : "TR")
	else { get_weaponname(slot, n, charsmax(n)); strtoupper(n); formatex(title, charsmax(title), "\yPintura: %s", n[7]); }
	new menu = menu_create(title, "theme_h")
	new item[64]
	if (slot >= SLOT_CT)
	{
		formatex(item, charsmax(item), "Modelo base: \y%s \d(trocar)", BASES[g_base[slot - SLOT_CT]])
		menu_additem(menu, item, "+base")
	}
	menu_additem(menu, "\wOriginal \d(sem pintura)", "+none")
	for (new i = 0; i < sizeof THEMES; i++)
	{
		formatex(item, charsmax(item), "%s%s", THEMES[i][t_name], slot && equal(g_sel[slot], THEMES[i][t_key]) ? " \y(em uso)" : "")
		menu_additem(menu, item, THEMES[i][t_key])
	}
	if (slot < SLOT_CT) for (new i = 0; i < g_packCount; i++)
	{
		formatex(item, charsmax(item), "Pacote: %s", g_packs[i])
		menu_additem(menu, item, g_packs[i])
	}
	menu_setprop(menu, MPROP_NEXTNAME, "Mais")
	menu_setprop(menu, MPROP_BACKNAME, "Anterior")
	menu_setprop(menu, MPROP_EXITNAME, "Voltar")
	menu_display(id, menu, page)
}

public theme_h(id, menu, item)
{
	new slot = g_slot[id]
	if (item == MENU_EXIT) { menu_destroy(menu); if (slot && slot < SLOT_CT) weapon_menu(id, (slot - 1) / 7); else cmd_menu(id); return PLUGIN_HANDLED; }
	new info[24], a, cb
	menu_item_getinfo(menu, item, a, info, charsmax(info), _, _, cb)
	menu_destroy(menu)
	if (equal(info, "+base"))
	{
		g_base[slot - SLOT_CT] = (g_base[slot - SLOT_CT] + 1) % sizeof BASES
		save_sel()
		theme_menu(id, slot)
		return PLUGIN_HANDLED
	}
	if (equal(info, "+none")) info[0] = 0
	if (slot) copy(g_sel[slot], 23, info)
	else
	{
		new vf[40]
		for (new w = 1; w <= 30; w++) if (weapon_file(w, vf, charsmax(vf))) copy(g_sel[w], 23, info)
	}
	picked(id)
	if (slot && slot < SLOT_CT) weapon_menu(id, (slot - 1) / 7)
	else cmd_menu(id)
	return PLUGIN_HANDLED
}

/* salva e mostra na hora o que ja estiver carregado neste mapa */
picked(id)
{
	save_sel()
	refresh(id)
	new pend
	for (new s = 1; s < SLOTS; s++) if (g_sel[s][0] && !is_live(s)) pend++
	if (pend) client_print_color(id, print_team_default, "^4[Skins]^1 Salvo! Use ^3Aplicar agora^1 no /skins para ver, ou espere a proxima troca de mapa.")
	else client_print_color(id, print_team_default, "^4[Skins]^1 Salvo!")
}

refresh(id)
{
	if (!is_user_alive(id)) return
	wear_weapon(id, get_user_weapon(id))
	wear_body(id)
}

apply_now(id)
{
	client_print_color(id, print_team_default, "^4[Skins]^1 Recarregando o mapa. Na primeira vez a pintura leva alguns segundos...")
	set_task(1.5, "reload_map")
}

public reload_map() { new m[32]; get_mapname(m, charsmax(m)); server_cmd("changelevel %s", m); }

public cmd_reset(id)
{
	if (!only_owner(id)) return PLUGIN_HANDLED
	for (new s = 0; s < SLOTS; s++) g_sel[s][0] = 0
	g_base[0] = 0; g_base[1] = 4
	save_sel()
	refresh(id)
	client_print_color(id, print_team_default, "^4[Skins]^1 Reset total: armas e personagens voltaram ao original.")
	return PLUGIN_HANDLED
}
