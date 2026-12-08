Texture act_coffre_bois[] = {
#include "actors/coffre/c_planches.rgba16.inc.c"
};

Texture act_coffre_or[] = {
#include "actors/coffre/r_or.rgba16.inc.c"
};

Lights1 coffre_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Lights1 coffre_lights_sombre = gdSPDefLights1(
	0x06, 0x06, 0x08,
	0x00, 0x00, 0x00, 0x28, 0x28, 0x28);

Vtx coffre_vtx_0[4] = {
	{{{-170, 150, 120}, 0, {-680, 480}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{170, 150, 120}, 0, {680, 480}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{170, 150, -120}, 0, {680, -480}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-170, 150, -120}, 0, {-680, -480}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx coffre_tri_0[] = {
	gsSPVertex(coffre_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_coffre_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_coffre_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(coffre_lights_sombre),
	gsSPEndDisplayList(),
};

Vtx coffre_vtx_1[20] = {
	{{{-170, 0, -120}, 0, {-480, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, 0, 120}, 0, {480, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, 150, 120}, 0, {480, -600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-170, 150, -120}, 0, {-480, -600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{170, 150, -120}, 0, {-480, -600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, 150, 120}, 0, {480, -600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, 0, 120}, 0, {480, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{170, 0, -120}, 0, {-480, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-170, 150, -120}, 0, {-680, -600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{170, 150, -120}, 0, {680, -600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{170, 0, -120}, 0, {680, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-170, 0, -120}, 0, {-680, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-170, 0, 120}, 0, {-680, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{170, 0, 120}, 0, {680, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{170, 150, 120}, 0, {680, -600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-170, 150, 120}, 0, {-680, -600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-170, 0, -120}, 0, {-680, -480}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{170, 0, -120}, 0, {680, -480}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{170, 0, 120}, 0, {680, 480}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-170, 0, 120}, 0, {-680, 480}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx coffre_tri_1[] = {
	gsSPVertex(coffre_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(coffre_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_coffre_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_coffre_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(coffre_lights),
	gsSPEndDisplayList(),
};

Vtx coffre_vtx_2[60] = {
	{{{-140, 152, 124}, 0, {-560, 496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-120, 152, 124}, 0, {-480, 496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-120, 152, -124}, 0, {-480, -496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, 152, -124}, 0, {-560, -496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, 0, -124}, 0, {-496, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 0, 124}, 0, {496, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 152, 124}, 0, {496, -608}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 152, -124}, 0, {-496, -608}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-120, 152, -124}, 0, {-496, -608}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, 152, 124}, 0, {496, -608}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, 0, 124}, 0, {496, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, 0, -124}, 0, {-496, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-140, 152, -124}, 0, {-560, -608}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-120, 152, -124}, 0, {-480, -608}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-120, 0, -124}, 0, {-480, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, 0, -124}, 0, {-560, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, 0, 124}, 0, {-560, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-120, 0, 124}, 0, {-480, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-120, 152, 124}, 0, {-480, -608}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-140, 152, 124}, 0, {-560, -608}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{120, 152, 124}, 0, {480, 496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 152, 124}, 0, {560, 496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 152, -124}, 0, {560, -496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{120, 152, -124}, 0, {480, -496}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{120, 0, -124}, 0, {-496, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, 0, 124}, 0, {496, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, 152, 124}, 0, {496, -608}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, 152, -124}, 0, {-496, -608}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{140, 152, -124}, 0, {-496, -608}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, 152, 124}, 0, {496, -608}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, 0, 124}, 0, {496, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, 0, -124}, 0, {-496, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{120, 152, -124}, 0, {480, -608}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, 152, -124}, 0, {560, -608}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, 0, -124}, 0, {560, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{120, 0, -124}, 0, {480, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{120, 0, 124}, 0, {480, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, 0, 124}, 0, {560, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, 152, 124}, 0, {560, -608}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{120, 152, 124}, 0, {480, -608}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-30, 140, 130}, 0, {-120, 520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{30, 140, 130}, 0, {120, 520}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{30, 140, 120}, 0, {120, 480}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-30, 140, 120}, 0, {-120, 480}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-30, 90, 120}, 0, {480, -360}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-30, 90, 130}, 0, {520, -360}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-30, 140, 130}, 0, {520, -560}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-30, 140, 120}, 0, {480, -560}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{30, 140, 120}, 0, {480, -560}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{30, 140, 130}, 0, {520, -560}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{30, 90, 130}, 0, {520, -360}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{30, 90, 120}, 0, {480, -360}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-30, 140, 120}, 0, {-120, -560}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{30, 140, 120}, 0, {120, -560}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{30, 90, 120}, 0, {120, -360}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-30, 90, 120}, 0, {-120, -360}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-30, 90, 130}, 0, {-120, -360}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{30, 90, 130}, 0, {120, -360}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{30, 140, 130}, 0, {120, -560}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-30, 140, 130}, 0, {-120, -560}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx coffre_tri_2[] = {
	gsSPVertex(coffre_vtx_2 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(coffre_vtx_2 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(coffre_vtx_2 + 32, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(coffre_vtx_2 + 48, 12, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSPEndDisplayList(),
};

Gfx mat_coffre_2[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_coffre_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(coffre_lights),
	gsSPEndDisplayList(),
};

Gfx coffre_dl[] = {
	gsSPDisplayList(mat_coffre_0),
	gsSPDisplayList(coffre_tri_0),
	gsSPDisplayList(mat_coffre_1),
	gsSPDisplayList(coffre_tri_1),
	gsSPDisplayList(mat_coffre_2),
	gsSPDisplayList(coffre_tri_2),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
