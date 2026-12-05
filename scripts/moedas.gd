class_name Moedas
extends RefCounted
# Economia estilo D&D: 1 peça de ouro (po) = 10 de prata (pp) = 100 de cobre (pc).
# O jogo guarda tudo em PEÇAS DE COBRE; aqui ficam a conversão e a formatação.

const COBRE_POR_PRATA := 10
const COBRE_POR_OURO := 100

const COR_OURO := Color(1.0, 0.85, 0.3)
const COR_PRATA := Color(0.82, 0.88, 0.96)
const COR_COBRE := Color(0.86, 0.5, 0.3)


# Separa um valor em (ouro, prata, cobre)
@warning_ignore("integer_division")
static func partes(cobre: int) -> Vector3i:
	var c := maxi(cobre, 0)
	return Vector3i(c / COBRE_POR_OURO, (c % COBRE_POR_OURO) / COBRE_POR_PRATA, c % COBRE_POR_PRATA)


# Ex.: 1234 -> "12 po 3 pp 4 pc"
static func formatar(cobre: int) -> String:
	var p := partes(cobre)
	var texto := ""
	if p.x > 0:
		texto += "%d po " % p.x
	if p.y > 0:
		texto += "%d pp " % p.y
	if p.z > 0 or texto == "":
		texto += "%d pc" % p.z
	return texto.strip_edges()


static func em_cobre(ouro: int) -> int:
	return ouro * COBRE_POR_OURO
