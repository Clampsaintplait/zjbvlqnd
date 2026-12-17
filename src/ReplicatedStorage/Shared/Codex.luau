--!strict
export type Card = { title: string, role: string, passive: string, color: Color3, base: { string }, ult: { string } }
local cards: { [string]: Card } = {
	Mira = {
		title = "Bell Initiate",
		role = "Striker",
		passive = "Build charge with hits. Guard just before impact to parry.",
		color = Color3.fromRGB(94, 213, 224),
		base = { "Rising Palm", "Flash Step", "Crescent", "Ground Pulse" },
		ult = { "Sky Palm", "Comet Step", "Moon Arc", "Quake" },
	},
}
local Codex = { cards = cards, order = { "Mira" } }
return Codex
