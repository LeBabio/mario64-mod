Texture act_g_toile[] = {
#include "actors/voile_tableau/g_toile.rgba16.inc.c"
};

Lights1 voile_tableau_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx voile_tableau_vtx_0[4] = {
	{{{0, 200, 87}, 0, {348, -800}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 200, -88}, 0, {-352, -800}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, -88}, 0, {-352, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 87}, 0, {348, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx voile_tableau_tri_0[] = {
	gsSPVertex(voile_tableau_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_voile_tableau_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_g_toile, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(voile_tableau_lights),
	gsSPEndDisplayList(),
};

Gfx voile_tableau_dl[] = {
	gsSPDisplayList(mat_voile_tableau_0),
	gsSPDisplayList(voile_tableau_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
