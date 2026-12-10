Texture act_livre_couv[] = {
#include "actors/livre_marche/c_couverture.rgba16.inc.c"
};

Texture act_livre_pages[] = {
#include "actors/livre_marche/c_pages.rgba16.inc.c"
};

Lights1 livre_marche_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx livre_marche_vtx_0[8] = {
	{{{-360, 0, 200}, 0, {-1440, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 0, 200}, 0, {0, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 0, -200}, 0, {0, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-360, 0, -200}, 0, {-1440, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-360, -120, -200}, 0, {-800, 480}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-360, -120, 200}, 0, {800, 480}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-360, 0, 200}, 0, {800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-360, 0, -200}, 0, {-800, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx livre_marche_tri_0[] = {
	gsSPVertex(livre_marche_vtx_0 + 0, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_livre_marche_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_livre_couv, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(livre_marche_lights),
	gsSPEndDisplayList(),
};

Vtx livre_marche_vtx_1[16] = {
	{{{0, 0, -200}, 0, {-800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 200}, 0, {800, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, -120, 200}, 0, {800, 480}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, -120, -200}, 0, {-800, 480}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-360, 0, -200}, 0, {-1440, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, 0, -200}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, -120, -200}, 0, {0, 480}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-360, -120, -200}, 0, {-1440, 480}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-360, -120, 200}, 0, {-1440, 480}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, -120, 200}, 0, {0, 480}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 0, 200}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-360, 0, 200}, 0, {-1440, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-360, -120, -200}, 0, {-1440, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, -120, -200}, 0, {0, -800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, -120, 200}, 0, {0, 800}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-360, -120, 200}, 0, {-1440, 800}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx livre_marche_tri_1[] = {
	gsSPVertex(livre_marche_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPEndDisplayList(),
};

Gfx mat_livre_marche_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_livre_pages, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(livre_marche_lights),
	gsSPEndDisplayList(),
};

Gfx livre_marche_dl[] = {
	gsSPDisplayList(mat_livre_marche_0),
	gsSPDisplayList(livre_marche_tri_0),
	gsSPDisplayList(mat_livre_marche_1),
	gsSPDisplayList(livre_marche_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
