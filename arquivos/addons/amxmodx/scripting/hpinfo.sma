#include <amxmodx>
#include <cstrike>
#include <csx>

new g_hudList, g_hudDmg, g_hudRecv

public plugin_init()
{
	register_plugin("HP Info", "1.0", "local")
	g_hudList = CreateHudSyncObj()
	g_hudDmg = CreateHudSyncObj()
	g_hudRecv = CreateHudSyncObj()
	set_task(0.5, "show_lists", _, _, _, "b")
}

public show_lists()
{
	new players[32], num
	get_players(players, num, "ch") // humanos vivos ou mortos

	for (new i = 0; i < num; i++)
	{
		new id = players[i]
		new CsTeams:myTeam = cs_get_user_team(id)
		if (myTeam != CS_TEAM_T && myTeam != CS_TEAM_CT)
			continue

		new allies[512], enemies[512], name[20], line[48]
		new all[32], n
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
				formatex(line, charsmax(line), "%s  %d HP  %d AP^n", name, get_user_health(p), get_user_armor(p))
			else
				formatex(line, charsmax(line), "%s  morto^n", name)
			if (t == myTeam) add(allies, charsmax(allies), line)
			else add(enemies, charsmax(enemies), line)
		}

		new text[1100]
		formatex(text, charsmax(text), "%s^n%s", allies, enemies)
		set_hudmessage(120, 220, 120, 0.01, 0.20, 0, 0.0, 0.6, 0.0, 0.0, -1)
		ShowSyncHudMsg(id, g_hudList, text)
	}
}

public client_damage(attacker, victim, damage, wpnindex, hitplace, TA)
{
	if (attacker == victim) return

	static const parts[][] = { "corpo", "cabeca", "peito", "barriga", "braco esq", "braco dir", "perna esq", "perna dir" }
	new part = (hitplace >= 0 && hitplace < sizeof parts) ? hitplace : 0

	if (is_user_connected(attacker) && !is_user_bot(attacker))
	{
		set_hudmessage(255, 200, 0, -1.0, 0.55, 0, 0.0, 1.2, 0.0, 0.2, -1)
		ShowSyncHudMsg(attacker, g_hudDmg, "-%d (%s) | restam %d HP", damage, parts[part], is_user_alive(victim) ? get_user_health(victim) : 0)
	}
	if (is_user_connected(victim) && !is_user_bot(victim))
	{
		new aname[20]
		get_user_name(attacker, aname, charsmax(aname))
		set_hudmessage(255, 60, 60, -1.0, 0.62, 0, 0.0, 1.2, 0.0, 0.2, -1)
		ShowSyncHudMsg(victim, g_hudRecv, "%s te acertou: -%d (%s)", aname, damage, parts[part])
	}
}
