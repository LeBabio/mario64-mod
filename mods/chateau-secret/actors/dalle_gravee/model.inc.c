Texture act_e_pierre_ruine[] = {
#include "actors/dalle_gravee/e_pierre_ruine.rgba16.inc.c"
};

Texture act_r_or[] = {
#include "actors/dalle_gravee/r_or.rgba16.inc.c"
};

Lights1 dalle_gravee_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx dalle_gravee_vtx_0[4] = {
	{{{-170, 0, 170}, 0, {-680, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{170, 0, 170}, 0, {680, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{170, 0, -170}, 0, {680, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-170, 0, -170}, 0, {-680, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx dalle_gravee_tri_0[] = {
	gsSPVertex(dalle_gravee_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_dalle_gravee_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(dalle_gravee_lights),
	gsSPEndDisplayList(),
};

Vtx dalle_gravee_vtx_1[20] = {
	{{{-170, -20, -170}, 0, {-680, 80}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, -20, 170}, 0, {680, 80}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, 0, 170}, 0, {680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, 0, -170}, 0, {-680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{170, 0, -170}, 0, {-680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, 0, 170}, 0, {680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, -20, 170}, 0, {680, 80}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, -20, -170}, 0, {-680, 80}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-170, 0, -170}, 0, {-680, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{170, 0, -170}, 0, {680, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{170, -20, -170}, 0, {680, 80}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-170, -20, -170}, 0, {-680, 80}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-170, -20, 170}, 0, {-680, 80}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{170, -20, 170}, 0, {680, 80}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{170, 0, 170}, 0, {680, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-170, 0, 170}, 0, {-680, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-170, -20, -170}, 0, {-680, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{170, -20, -170}, 0, {680, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{170, -20, 170}, 0, {680, 680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-170, -20, 170}, 0, {-680, 680}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx dalle_gravee_tri_1[] = {
	gsSPVertex(dalle_gravee_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(dalle_gravee_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_dalle_gravee_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_e_pierre_ruine, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(dalle_gravee_lights),
	gsSPEndDisplayList(),
};

Gfx dalle_gravee_dl[] = {
	gsSPDisplayList(mat_dalle_gravee_0),
	gsSPDisplayList(dalle_gravee_tri_0),
	gsSPDisplayList(mat_dalle_gravee_1),
	gsSPDisplayList(dalle_gravee_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
