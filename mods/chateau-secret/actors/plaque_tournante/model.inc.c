Texture act_r_bois[] = {
#include "actors/plaque_tournante/r_bois.rgba16.inc.c"
};

Lights1 plaque_tournante_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx plaque_tournante_vtx_0[24] = {
	{{{-800, 0, 130}, 0, {-3200, 520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{800, 0, 130}, 0, {3200, 520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{800, 0, -130}, 0, {3200, -520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-800, 0, -130}, 0, {-3200, -520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-800, -60, -130}, 0, {-520, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-800, -60, 130}, 0, {520, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-800, 0, 130}, 0, {520, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-800, 0, -130}, 0, {-520, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{800, 0, -130}, 0, {-520, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{800, 0, 130}, 0, {520, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{800, -60, 130}, 0, {520, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{800, -60, -130}, 0, {-520, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-800, 0, -130}, 0, {-3200, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{800, 0, -130}, 0, {3200, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{800, -60, -130}, 0, {3200, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-800, -60, -130}, 0, {-3200, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-800, -60, 130}, 0, {-3200, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{800, -60, 130}, 0, {3200, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{800, 0, 130}, 0, {3200, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-800, 0, 130}, 0, {-3200, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-800, -60, -130}, 0, {-3200, -520}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{800, -60, -130}, 0, {3200, -520}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{800, -60, 130}, 0, {3200, 520}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-800, -60, 130}, 0, {-3200, 520}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx plaque_tournante_tri_0[] = {
	gsSPVertex(plaque_tournante_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(plaque_tournante_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_plaque_tournante_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(plaque_tournante_lights),
	gsSPEndDisplayList(),
};

Gfx plaque_tournante_dl[] = {
	gsSPDisplayList(mat_plaque_tournante_0),
	gsSPDisplayList(plaque_tournante_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
