Texture act_trappe_dalles[] = {
#include "actors/trappe_hall/c_dalles.rgba16.inc.c"
};

Lights1 trappe_hall_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx trappe_hall_vtx_0[24] = {
	{{{0, 0, 255}, 0, {0, 1020}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{255, 0, 255}, 0, {1020, 1020}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{255, 0, -255}, 0, {1020, -1020}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 0, -255}, 0, {0, -1020}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, -12, -255}, 0, {-1020, 48}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, -12, 255}, 0, {1020, 48}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 255}, 0, {1020, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, -255}, 0, {-1020, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{255, 0, -255}, 0, {-1020, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{255, 0, 255}, 0, {1020, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{255, -12, 255}, 0, {1020, 48}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{255, -12, -255}, 0, {-1020, 48}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 0, -255}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{255, 0, -255}, 0, {1020, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{255, -12, -255}, 0, {1020, 48}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, -12, -255}, 0, {0, 48}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, -12, 255}, 0, {0, 48}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{255, -12, 255}, 0, {1020, 48}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{255, 0, 255}, 0, {1020, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 0, 255}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, -12, -255}, 0, {0, -1020}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{255, -12, -255}, 0, {1020, -1020}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{255, -12, 255}, 0, {1020, 1020}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, -12, 255}, 0, {0, 1020}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx trappe_hall_tri_0[] = {
	gsSPVertex(trappe_hall_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(trappe_hall_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trappe_hall_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_trappe_dalles, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trappe_hall_lights),
	gsSPEndDisplayList(),
};

Gfx trappe_hall_dl[] = {
	gsSPDisplayList(mat_trappe_hall_0),
	gsSPDisplayList(trappe_hall_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
