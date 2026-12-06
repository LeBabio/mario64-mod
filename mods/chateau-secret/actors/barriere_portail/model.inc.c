Texture act_r_bois[] = {
#include "actors/barriere_portail/r_bois.rgba16.inc.c"
};

Lights1 barriere_portail_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx barriere_portail_vtx_0[24] = {
	{{{-280, 300, 30}, 0, {-1120, 120}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{280, 300, 30}, 0, {1120, 120}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{280, 300, -30}, 0, {1120, -120}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-280, 300, -30}, 0, {-1120, -120}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-280, 0, -30}, 0, {-120, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, 0, 30}, 0, {120, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, 300, 30}, 0, {120, -1200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-280, 300, -30}, 0, {-120, -1200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{280, 300, -30}, 0, {-120, -1200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, 300, 30}, 0, {120, -1200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, 0, 30}, 0, {120, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{280, 0, -30}, 0, {-120, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-280, 300, -30}, 0, {-1120, -1200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{280, 300, -30}, 0, {1120, -1200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{280, 0, -30}, 0, {1120, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-280, 0, -30}, 0, {-1120, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-280, 0, 30}, 0, {-1120, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{280, 0, 30}, 0, {1120, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{280, 300, 30}, 0, {1120, -1200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-280, 300, 30}, 0, {-1120, -1200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-280, 0, -30}, 0, {-1120, -120}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{280, 0, -30}, 0, {1120, -120}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{280, 0, 30}, 0, {1120, 120}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-280, 0, 30}, 0, {-1120, 120}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx barriere_portail_tri_0[] = {
	gsSPVertex(barriere_portail_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(barriere_portail_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_barriere_portail_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(barriere_portail_lights),
	gsSPEndDisplayList(),
};

Gfx barriere_portail_dl[] = {
	gsSPDisplayList(mat_barriere_portail_0),
	gsSPDisplayList(barriere_portail_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
