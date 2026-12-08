Texture act_f_bois_peint[] = {
#include "actors/trapeze/f_bois_peint.rgba16.inc.c"
};

Texture act_f_toile_rouge[] = {
#include "actors/trapeze/f_toile_rouge.rgba16.inc.c"
};

Lights1 trapeze_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx trapeze_vtx_0[4] = {
	{{{-150, 0, 260}, 0, {-600, 1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{150, 0, 260}, 0, {600, 1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{150, 0, -260}, 0, {600, -1040}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-150, 0, -260}, 0, {-600, -1040}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx trapeze_tri_0[] = {
	gsSPVertex(trapeze_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trapeze_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_bois_peint, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trapeze_lights),
	gsSPEndDisplayList(),
};

Vtx trapeze_vtx_1[20] = {
	{{{-150, -40, -260}, 0, {-1040, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-150, -40, 260}, 0, {1040, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-150, 0, 260}, 0, {1040, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-150, 0, -260}, 0, {-1040, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{150, 0, -260}, 0, {-1040, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{150, 0, 260}, 0, {1040, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{150, -40, 260}, 0, {1040, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{150, -40, -260}, 0, {-1040, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-150, 0, -260}, 0, {-600, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{150, 0, -260}, 0, {600, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{150, -40, -260}, 0, {600, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-150, -40, -260}, 0, {-600, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-150, -40, 260}, 0, {-600, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{150, -40, 260}, 0, {600, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{150, 0, 260}, 0, {600, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-150, 0, 260}, 0, {-600, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-150, -40, -260}, 0, {-600, -1040}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{150, -40, -260}, 0, {600, -1040}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{150, -40, 260}, 0, {600, 1040}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-150, -40, 260}, 0, {-600, 1040}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx trapeze_tri_1[] = {
	gsSPVertex(trapeze_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(trapeze_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trapeze_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_toile_rouge, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trapeze_lights),
	gsSPEndDisplayList(),
};

Gfx trapeze_dl[] = {
	gsSPDisplayList(mat_trapeze_0),
	gsSPDisplayList(trapeze_tri_0),
	gsSPDisplayList(mat_trapeze_1),
	gsSPDisplayList(trapeze_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
