Texture act_livre_or[] = {
#include "actors/livre_or/r_or.rgba16.inc.c"
};

Texture act_livre_or_pages[] = {
#include "actors/livre_or/c_pages.rgba16.inc.c"
};

Lights1 livre_or_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx livre_or_vtx_0[12] = {
	{{{-70, 300, 60}, 0, {-280, 240}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 300, 60}, 0, {0, 240}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 300, -60}, 0, {0, -240}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-70, 300, -60}, 0, {-280, -240}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 300, -60}, 0, {-240, -1200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 300, 60}, 0, {240, -1200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 60}, 0, {240, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 0, -60}, 0, {-240, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-70, 0, -60}, 0, {-280, -240}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, 0, -60}, 0, {0, -240}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, 0, 60}, 0, {0, 240}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-70, 0, 60}, 0, {-280, 240}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx livre_or_tri_0[] = {
	gsSPVertex(livre_or_vtx_0 + 0, 12, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSPEndDisplayList(),
};

Gfx mat_livre_or_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_livre_or_pages, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(livre_or_lights),
	gsSPEndDisplayList(),
};

Vtx livre_or_vtx_1[12] = {
	{{{-70, 0, -60}, 0, {-240, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, 0, 60}, 0, {240, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, 300, 60}, 0, {240, -1200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, 300, -60}, 0, {-240, -1200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, 300, -60}, 0, {-280, -1200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, 300, -60}, 0, {0, -1200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, 0, -60}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-70, 0, -60}, 0, {-280, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-70, 0, 60}, 0, {-280, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 0, 60}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 300, 60}, 0, {0, -1200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-70, 300, 60}, 0, {-280, -1200}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx livre_or_tri_1[] = {
	gsSPVertex(livre_or_vtx_1 + 0, 12, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSPEndDisplayList(),
};

Gfx mat_livre_or_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_livre_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(livre_or_lights),
	gsSPEndDisplayList(),
};

Gfx livre_or_dl[] = {
	gsSPDisplayList(mat_livre_or_0),
	gsSPDisplayList(livre_or_tri_0),
	gsSPDisplayList(mat_livre_or_1),
	gsSPDisplayList(livre_or_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
