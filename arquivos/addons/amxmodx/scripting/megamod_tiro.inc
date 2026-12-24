/* Saber se um tiro saiu de verdade.
   O jogo chama PrimaryAttack a cada quadro enquanto o botao esta apertado, e as armas
   semiautomaticas (pistolas) so disparam no primeiro. Registre shot_pre antes do ataque
   e pergunte shot_fired depois. */

new g_shotClip[33]

public shot_pre(ent)
{
	new id = get_pdata_cbase(ent, 41, 4)
	if (id >= 1 && id <= 32) g_shotClip[id] = cs_get_weapon_ammo(ent)
}

/* tinha bala antes e a arma marcou o intervalo ate o proximo tiro (46 = m_flNextPrimaryAttack) */
bool:shot_fired(ent, id) { return g_shotClip[id] > 0 && get_pdata_float(ent, 46, 4) > 0.0; }

/* arma pronta para atirar na hora, sem esperar a animacao de sacar (83 = m_flNextAttack) */
stock ready_to_shoot(id) { set_pdata_float(id, 83, 0.0, 5); }
