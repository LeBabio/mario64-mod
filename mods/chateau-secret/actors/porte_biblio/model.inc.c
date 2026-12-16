Texture act_biblio_bois[] = {
#include "actors/porte_biblio/c_boiserie.rgba16.inc.c"
};

Texture act_biblio_livres[] = {
#include "actors/porte_biblio/c_livres.rgba16.inc.c"
};

Lights1 porte_biblio_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx porte_biblio_vtx_0[20] = {
	{{{0, 600, 0}, 0, {0, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{60, 600, 0}, 0, {720, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{60, 600, -300}, 0, {720, -3600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 600, -300}, 0, {0, -3600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{60, 600, -300}, 0, {-3600, -7200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, 600, 0}, 0, {0, -7200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, 0, 0}, 0, {0, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, 0, -300}, 0, {-3600, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{0, 600, -300}, 0, {0, -7200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{60, 600, -300}, 0, {720, -7200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{60, 0, -300}, 0, {720, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, 0, -300}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{0, 0, 0}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{60, 0, 0}, 0, {720, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{60, 600, 0}, 0, {720, -7200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 600, 0}, 0, {0, -7200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{0, 0, -300}, 0, {0, -3600}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{60, 0, -300}, 0, {720, -3600}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{60, 0, 0}, 0, {720, 0}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{0, 0, 0}, 0, {0, 0}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx porte_biblio_tri_0[] = {
	gsSPVertex(porte_biblio_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(porte_biblio_vtx_0 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_porte_biblio_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_biblio_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(porte_biblio_lights),
	gsSPEndDisplayList(),
};

Vtx porte_biblio_vtx_1[4] = {
	{{{0, 0, -300}, 0, {-3600, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 0}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 600, 0}, 0, {0, -7200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 600, -300}, 0, {-3600, -7200}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx porte_biblio_tri_1[] = {
	gsSPVertex(porte_biblio_vtx_1 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_porte_biblio_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_biblio_livres, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(porte_biblio_lights),
	gsSPEndDisplayList(),
};

Gfx porte_biblio_dl[] = {
	gsSPDisplayList(mat_porte_biblio_0),
	gsSPDisplayList(porte_biblio_tri_0),
	gsSPDisplayList(mat_porte_biblio_1),
	gsSPDisplayList(porte_biblio_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
