Texture act_plaque_15[] = {
#include "actors/plaque_15/plaque_15.rgba16.inc.c"
};

Lights1 plaque_15_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx plaque_15_vtx_0[4] = {
	{{{-90, 0, 0}, 0, {0, 1024}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{90, 0, 0}, 0, {2048, 1024}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{90, 90, 0}, 0, {2048, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-90, 90, 0}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx plaque_15_tri_0[] = {
	gsSPVertex(plaque_15_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_plaque_15_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_plaque_15, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(plaque_15_lights),
	gsSPEndDisplayList(),
};

Gfx plaque_15_dl[] = {
	gsSPDisplayList(mat_plaque_15_0),
	gsSPDisplayList(plaque_15_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
