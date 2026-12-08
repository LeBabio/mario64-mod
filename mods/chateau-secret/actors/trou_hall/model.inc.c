Texture act_trappe_dalles[] = {
#include "actors/trappe_hall/c_dalles.rgba16.inc.c"
};

Lights1 trou_hall_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Lights1 trou_hall_lights_sombre = gdSPDefLights1(
	0x06, 0x06, 0x08,
	0x00, 0x00, 0x00, 0x28, 0x28, 0x28);

Vtx trou_hall_vtx_0[4] = {
	{{{-260, 0, -260}, 0, {-1040, -1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-260, 0, 260}, 0, {-1040, 1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{260, 0, 260}, 0, {1040, 1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{260, 0, -260}, 0, {1040, -1040}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx trou_hall_tri_0[] = {
	gsSPVertex(trou_hall_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trou_hall_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_trappe_dalles, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trou_hall_lights_sombre),
	gsSPEndDisplayList(),
};

Gfx trou_hall_dl[] = {
	gsSPDisplayList(mat_trou_hall_0),
	gsSPDisplayList(trou_hall_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
