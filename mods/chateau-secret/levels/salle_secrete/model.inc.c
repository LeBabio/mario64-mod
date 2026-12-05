Texture c_boiserie[] = {
#include "levels/galerie/c_boiserie.rgba16.inc.c"
};

Texture c_dalles[] = {
#include "levels/galerie/c_dalles.rgba16.inc.c"
};

Texture c_marbre[] = {
#include "levels/galerie/c_marbre.rgba16.inc.c"
};

Texture c_pierre[] = {
#include "levels/galerie/c_pierre.rgba16.inc.c"
};

Lights1 salle_secrete_z1_lights = gdSPDefLights1(
	0x7F, 0x7F, 0x7F,
	0xFE, 0xFE, 0xFE, 0x28, 0x28, 0x28);

Vtx salle_secrete_z1_vtx_0[4] = {
	{{{-1500, 0, 1400}, 0, {-6000, 5600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1500, 0, 1400}, 0, {6000, 5600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1500, 0, -2600}, 0, {6000, -10400}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1500, 0, -2600}, 0, {-6000, -10400}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx salle_secrete_z1_tri_0[] = {
	gsSPVertex(salle_secrete_z1_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_salle_secrete_z1_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(c_marbre, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(salle_secrete_z1_lights),
	gsSPEndDisplayList(),
};

Vtx salle_secrete_z1_vtx_1[4] = {
	{{{-1500, 1800, -2600}, 0, {-6000, -10400}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1500, 1800, -2600}, 0, {6000, -10400}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1500, 1800, 1400}, 0, {6000, 5600}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-1500, 1800, 1400}, 0, {-6000, 5600}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx salle_secrete_z1_tri_1[] = {
	gsSPVertex(salle_secrete_z1_vtx_1 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_salle_secrete_z1_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(c_boiserie, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(salle_secrete_z1_lights),
	gsSPEndDisplayList(),
};

Vtx salle_secrete_z1_vtx_2[16] = {
	{{{-1500, 0, -2600}, 0, {-6000, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1500, 0, -2600}, 0, {6000, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1500, 1800, -2600}, 0, {6000, -7200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-1500, 1800, -2600}, 0, {-6000, -7200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-1500, 1800, 1400}, 0, {-6000, -7200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1500, 1800, 1400}, 0, {6000, -7200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1500, 0, 1400}, 0, {6000, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-1500, 0, 1400}, 0, {-6000, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-1500, 1800, -2600}, 0, {-10400, -7200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-1500, 1800, 1400}, 0, {5600, -7200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-1500, 0, 1400}, 0, {5600, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-1500, 0, -2600}, 0, {-10400, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1500, 0, -2600}, 0, {-10400, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{1500, 0, 1400}, 0, {5600, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{1500, 1800, 1400}, 0, {5600, -7200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{1500, 1800, -2600}, 0, {-10400, -7200}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx salle_secrete_z1_tri_2[] = {
	gsSPVertex(salle_secrete_z1_vtx_2 + 0, 16, 0),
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

Gfx mat_salle_secrete_z1_2[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(c_pierre, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(salle_secrete_z1_lights),
	gsSPEndDisplayList(),
};

Vtx salle_secrete_z1_vtx_3[80] = {
	{{{-300, 250, 300}, 0, {-1200, 1200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{300, 250, 300}, 0, {1200, 1200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{300, 250, -300}, 0, {1200, -1200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-300, 250, -300}, 0, {-1200, -1200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-300, 0, -300}, 0, {-1200, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-300, 0, 300}, 0, {1200, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-300, 250, 300}, 0, {1200, -1000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-300, 250, -300}, 0, {-1200, -1000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{300, 250, -300}, 0, {-1200, -1000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{300, 250, 300}, 0, {1200, -1000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{300, 0, 300}, 0, {1200, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{300, 0, -300}, 0, {-1200, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-300, 250, -300}, 0, {-1200, -1000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{300, 250, -300}, 0, {1200, -1000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{300, 0, -300}, 0, {1200, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-300, 0, -300}, 0, {-1200, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-300, 0, 300}, 0, {-1200, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{300, 0, 300}, 0, {1200, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{300, 250, 300}, 0, {1200, -1000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-300, 250, 300}, 0, {-1200, -1000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{500, 500, -400}, 0, {2000, -1600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1100, 500, -400}, 0, {4400, -1600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1100, 500, -900}, 0, {4400, -3600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{500, 500, -900}, 0, {2000, -3600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{500, 0, -900}, 0, {-3600, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{500, 0, -400}, 0, {-1600, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{500, 500, -400}, 0, {-1600, -2000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{500, 500, -900}, 0, {-3600, -2000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{1100, 500, -900}, 0, {-3600, -2000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1100, 500, -400}, 0, {-1600, -2000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1100, 0, -400}, 0, {-1600, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1100, 0, -900}, 0, {-3600, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{500, 500, -900}, 0, {2000, -2000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1100, 500, -900}, 0, {4400, -2000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1100, 0, -900}, 0, {4400, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{500, 0, -900}, 0, {2000, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{500, 0, -400}, 0, {2000, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1100, 0, -400}, 0, {4400, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1100, 500, -400}, 0, {4400, -2000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{500, 500, -400}, 0, {2000, -2000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, 750, -1000}, 0, {-800, -4000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{400, 750, -1000}, 0, {1600, -4000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{400, 750, -1500}, 0, {1600, -6000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 750, -1500}, 0, {-800, -6000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-200, 0, -1500}, 0, {-6000, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 0, -1000}, 0, {-4000, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 750, -1000}, 0, {-4000, -3000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-200, 750, -1500}, 0, {-6000, -3000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{400, 750, -1500}, 0, {-6000, -3000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{400, 750, -1000}, 0, {-4000, -3000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{400, 0, -1000}, 0, {-4000, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{400, 0, -1500}, 0, {-6000, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-200, 750, -1500}, 0, {-800, -3000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{400, 750, -1500}, 0, {1600, -3000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{400, 0, -1500}, 0, {1600, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, 0, -1500}, 0, {-800, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-200, 0, -1000}, 0, {-800, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{400, 0, -1000}, 0, {1600, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{400, 750, -1000}, 0, {1600, -3000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-200, 750, -1000}, 0, {-800, -3000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-1500, 1000, -1800}, 0, {-6000, -7200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1500, 1000, -1800}, 0, {6000, -7200}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1500, 1000, -2600}, 0, {6000, -10400}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1500, 1000, -2600}, 0, {-6000, -10400}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1500, 0, -2600}, 0, {-10400, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-1500, 0, -1800}, 0, {-7200, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-1500, 1000, -1800}, 0, {-7200, -4000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-1500, 1000, -2600}, 0, {-10400, -4000}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{1500, 1000, -2600}, 0, {-10400, -4000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1500, 1000, -1800}, 0, {-7200, -4000}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1500, 0, -1800}, 0, {-7200, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{1500, 0, -2600}, 0, {-10400, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-1500, 1000, -2600}, 0, {-6000, -4000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1500, 1000, -2600}, 0, {6000, -4000}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{1500, 0, -2600}, 0, {6000, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-1500, 0, -2600}, 0, {-6000, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-1500, 0, -1800}, 0, {-6000, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1500, 0, -1800}, 0, {6000, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{1500, 1000, -1800}, 0, {6000, -4000}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-1500, 1000, -1800}, 0, {-6000, -4000}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx salle_secrete_z1_tri_3[] = {
	gsSPVertex(salle_secrete_z1_vtx_3 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(salle_secrete_z1_vtx_3 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(salle_secrete_z1_vtx_3 + 32, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(salle_secrete_z1_vtx_3 + 48, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(salle_secrete_z1_vtx_3 + 64, 16, 0),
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

Gfx mat_salle_secrete_z1_3[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(c_dalles, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(salle_secrete_z1_lights),
	gsSPEndDisplayList(),
};

Gfx salle_secrete_z1_dl[] = {
	gsSPDisplayList(mat_salle_secrete_z1_0),
	gsSPDisplayList(salle_secrete_z1_tri_0),
	gsSPDisplayList(mat_salle_secrete_z1_1),
	gsSPDisplayList(salle_secrete_z1_tri_1),
	gsSPDisplayList(mat_salle_secrete_z1_2),
	gsSPDisplayList(salle_secrete_z1_tri_2),
	gsSPDisplayList(mat_salle_secrete_z1_3),
	gsSPDisplayList(salle_secrete_z1_tri_3),
	gsSPEndDisplayList(),
};

Gfx salle_secrete_dl_revert[] = {
	gsDPPipeSync(),
	gsSPSetGeometryMode(G_LIGHTING),
	gsSPClearGeometryMode(G_TEXTURE_GEN),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsDPSetAlphaCompare(G_AC_NONE),
	gsSPEndDisplayList(),
};
