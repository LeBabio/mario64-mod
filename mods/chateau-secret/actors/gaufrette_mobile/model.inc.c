Texture act_gaufrette[] = {
#include "actors/gaufrette_mobile/gaufrette.rgba16.inc.c"
};

Texture act_genoise[] = {
#include "actors/gaufrette_mobile/genoise.rgba16.inc.c"
};

Lights1 gaufrette_mobile_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx gaufrette_mobile_vtx_0[4] = {
	{{{-200, 0, 200}, 0, {-800, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{200, 0, -200}, 0, {800, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx gaufrette_mobile_tri_0[] = {
	gsSPVertex(gaufrette_mobile_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_gaufrette_mobile_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_gaufrette, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(gaufrette_mobile_lights),
	gsSPEndDisplayList(),
};

Vtx gaufrette_mobile_vtx_1[20] = {
	{{{-200, -60, -200}, 0, {-800, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, -60, 200}, 0, {800, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, 200}, 0, {800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{200, 0, -200}, 0, {-800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, -60, 200}, 0, {800, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{200, -60, -200}, 0, {-800, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, -200}, 0, {-800, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, 0, -200}, 0, {800, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{200, -60, -200}, 0, {800, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, -60, -200}, 0, {-800, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, -60, 200}, 0, {-800, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, -60, 200}, 0, {800, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{200, 0, 200}, 0, {800, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, 0, 200}, 0, {-800, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, -60, -200}, 0, {-800, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{200, -60, -200}, 0, {800, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{200, -60, 200}, 0, {800, 800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-200, -60, 200}, 0, {-800, 800}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx gaufrette_mobile_tri_1[] = {
	gsSPVertex(gaufrette_mobile_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(gaufrette_mobile_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_gaufrette_mobile_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_genoise, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(gaufrette_mobile_lights),
	gsSPEndDisplayList(),
};

Gfx gaufrette_mobile_dl[] = {
	gsSPDisplayList(mat_gaufrette_mobile_0),
	gsSPDisplayList(gaufrette_mobile_tri_0),
	gsSPDisplayList(mat_gaufrette_mobile_1),
	gsSPDisplayList(gaufrette_mobile_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
