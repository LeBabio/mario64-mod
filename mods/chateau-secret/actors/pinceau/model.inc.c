Texture act_g_peinture[] = {
#include "actors/pinceau/g_peinture.rgba16.inc.c"
};

Texture act_r_bois[] = {
#include "actors/pinceau/r_bois.rgba16.inc.c"
};

Texture act_r_or[] = {
#include "actors/pinceau/r_or.rgba16.inc.c"
};

Lights1 pinceau_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx pinceau_vtx_0[16] = {
	{{{-13, -60, -13}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-13, 120, -13}, 0, {720, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{13, 120, -13}, 0, {720, -104}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{13, -60, -13}, 0, {0, -104}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-13, -60, 13}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-13, 120, 13}, 0, {720, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-13, 120, -13}, 0, {720, -104}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-13, -60, -13}, 0, {0, -104}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{13, -60, 13}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{13, 120, 13}, 0, {720, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-13, 120, 13}, 0, {720, -104}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-13, -60, 13}, 0, {0, -104}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{13, -60, -13}, 0, {0, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{13, 120, -13}, 0, {720, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{13, 120, 13}, 0, {720, -104}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{13, -60, 13}, 0, {0, -104}, {0x7F, 0x00, 0x00, 0xFF}}},
};

Gfx pinceau_tri_0[] = {
	gsSPVertex(pinceau_vtx_0 + 0, 16, 0),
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

Gfx mat_pinceau_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(pinceau_lights),
	gsSPEndDisplayList(),
};

Vtx pinceau_vtx_1[16] = {
	{{{-17, 120, -17}, 0, {0, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-17, 150, -17}, 0, {120, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{17, 150, -17}, 0, {120, -136}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{17, 120, -17}, 0, {0, -136}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-17, 120, 17}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-17, 150, 17}, 0, {120, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-17, 150, -17}, 0, {120, -136}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-17, 120, -17}, 0, {0, -136}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{17, 120, 17}, 0, {0, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{17, 150, 17}, 0, {120, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-17, 150, 17}, 0, {120, -136}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-17, 120, 17}, 0, {0, -136}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{17, 120, -17}, 0, {0, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{17, 150, -17}, 0, {120, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{17, 150, 17}, 0, {120, -136}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{17, 120, 17}, 0, {0, -136}, {0x7F, 0x00, 0x00, 0xFF}}},
};

Gfx pinceau_tri_1[] = {
	gsSPVertex(pinceau_vtx_1 + 0, 16, 0),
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

Gfx mat_pinceau_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(pinceau_lights),
	gsSPEndDisplayList(),
};

Vtx pinceau_vtx_2[32] = {
	{{{6, 230, 2}, 0, {36, 331}, {0x57, 0x22, 0x57, 0xFF}}},
	{{{2, 230, 6}, 0, {59, 331}, {0x57, 0x22, 0x57, 0xFF}}},
	{{{11, 150, 28}, 0, {96, 0}, {0x57, 0x22, 0x57, 0xFF}}},
	{{{28, 150, 11}, 0, {0, 0}, {0x57, 0x22, 0x57, 0xFF}}},
	{{{2, 230, 6}, 0, {36, 331}, {0x00, 0x22, 0x7A, 0xFF}}},
	{{{-2, 230, 6}, 0, {52, 331}, {0x00, 0x22, 0x7A, 0xFF}}},
	{{{-11, 150, 28}, 0, {88, 0}, {0x00, 0x22, 0x7A, 0xFF}}},
	{{{11, 150, 28}, 0, {0, 0}, {0x00, 0x22, 0x7A, 0xFF}}},
	{{{-2, 230, 6}, 0, {36, 331}, {0xA9, 0x22, 0x57, 0xFF}}},
	{{{-6, 230, 2}, 0, {59, 331}, {0xA9, 0x22, 0x57, 0xFF}}},
	{{{-28, 150, 11}, 0, {96, 0}, {0xA9, 0x22, 0x57, 0xFF}}},
	{{{-11, 150, 28}, 0, {0, 0}, {0xA9, 0x22, 0x57, 0xFF}}},
	{{{-6, 230, 2}, 0, {36, 331}, {0x86, 0x22, 0x00, 0xFF}}},
	{{{-6, 230, -2}, 0, {52, 331}, {0x86, 0x22, 0x00, 0xFF}}},
	{{{-28, 150, -11}, 0, {88, 0}, {0x86, 0x22, 0x00, 0xFF}}},
	{{{-28, 150, 11}, 0, {0, 0}, {0x86, 0x22, 0x00, 0xFF}}},
	{{{-6, 230, -2}, 0, {36, 331}, {0xA9, 0x22, 0xA9, 0xFF}}},
	{{{-2, 230, -6}, 0, {59, 331}, {0xA9, 0x22, 0xA9, 0xFF}}},
	{{{-11, 150, -28}, 0, {96, 0}, {0xA9, 0x22, 0xA9, 0xFF}}},
	{{{-28, 150, -11}, 0, {0, 0}, {0xA9, 0x22, 0xA9, 0xFF}}},
	{{{-2, 230, -6}, 0, {36, 331}, {0x00, 0x22, 0x86, 0xFF}}},
	{{{2, 230, -6}, 0, {52, 331}, {0x00, 0x22, 0x86, 0xFF}}},
	{{{11, 150, -28}, 0, {88, 0}, {0x00, 0x22, 0x86, 0xFF}}},
	{{{-11, 150, -28}, 0, {0, 0}, {0x00, 0x22, 0x86, 0xFF}}},
	{{{2, 230, -6}, 0, {36, 331}, {0x57, 0x22, 0xA9, 0xFF}}},
	{{{6, 230, -2}, 0, {59, 331}, {0x57, 0x22, 0xA9, 0xFF}}},
	{{{28, 150, -11}, 0, {96, 0}, {0x57, 0x22, 0xA9, 0xFF}}},
	{{{11, 150, -28}, 0, {0, 0}, {0x57, 0x22, 0xA9, 0xFF}}},
	{{{6, 230, -2}, 0, {36, 331}, {0x7A, 0x22, 0x00, 0xFF}}},
	{{{6, 230, 2}, 0, {52, 331}, {0x7A, 0x22, 0x00, 0xFF}}},
	{{{28, 150, 11}, 0, {88, 0}, {0x7A, 0x22, 0x00, 0xFF}}},
	{{{28, 150, -11}, 0, {0, 0}, {0x7A, 0x22, 0x00, 0xFF}}},
};

Gfx pinceau_tri_2[] = {
	gsSPVertex(pinceau_vtx_2 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(pinceau_vtx_2 + 16, 16, 0),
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

Gfx mat_pinceau_2[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_g_peinture, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(pinceau_lights),
	gsSPEndDisplayList(),
};

Gfx pinceau_dl[] = {
	gsSPDisplayList(mat_pinceau_0),
	gsSPDisplayList(pinceau_tri_0),
	gsSPDisplayList(mat_pinceau_1),
	gsSPDisplayList(pinceau_tri_1),
	gsSPDisplayList(mat_pinceau_2),
	gsSPDisplayList(pinceau_tri_2),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
