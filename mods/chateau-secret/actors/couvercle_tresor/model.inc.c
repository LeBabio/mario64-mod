Texture act_r_bois[] = {
#include "actors/couvercle_tresor/r_bois.rgba16.inc.c"
};

Texture act_r_or[] = {
#include "actors/couvercle_tresor/r_or.rgba16.inc.c"
};

Lights1 couvercle_tresor_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx couvercle_tresor_vtx_0[24] = {
	{{{-176, 50, 0}, 0, {-704, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{176, 50, 0}, 0, {704, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{176, 50, -248}, 0, {704, -992}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-176, 50, -248}, 0, {-704, -992}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-176, 0, -248}, 0, {-992, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-176, 0, 0}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-176, 50, 0}, 0, {0, -200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-176, 50, -248}, 0, {-992, -200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{176, 50, -248}, 0, {-992, -200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{176, 50, 0}, 0, {0, -200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{176, 0, 0}, 0, {0, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{176, 0, -248}, 0, {-992, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-176, 50, -248}, 0, {-704, -200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{176, 50, -248}, 0, {704, -200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{176, 0, -248}, 0, {704, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-176, 0, -248}, 0, {-704, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-176, 0, 0}, 0, {-704, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{176, 0, 0}, 0, {704, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{176, 50, 0}, 0, {704, -200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-176, 50, 0}, 0, {-704, -200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-176, 0, -248}, 0, {-704, -992}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{176, 0, -248}, 0, {704, -992}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{176, 0, 0}, 0, {704, 0}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-176, 0, 0}, 0, {-704, 0}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx couvercle_tresor_tri_0[] = {
	gsSPVertex(couvercle_tresor_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(couvercle_tresor_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_couvercle_tresor_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_bois, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(couvercle_tresor_lights),
	gsSPEndDisplayList(),
};

Vtx couvercle_tresor_vtx_1[40] = {
	{{{-140, 54, 2}, 0, {-560, 8}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-120, 54, 2}, 0, {-480, 8}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-120, 54, -252}, 0, {-480, -1008}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, 54, -252}, 0, {-560, -1008}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-140, -2, -252}, 0, {-1008, 8}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, -2, 2}, 0, {8, 8}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 54, 2}, 0, {8, -216}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-140, 54, -252}, 0, {-1008, -216}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-120, 54, -252}, 0, {-1008, -216}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, 54, 2}, 0, {8, -216}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, -2, 2}, 0, {8, 8}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-120, -2, -252}, 0, {-1008, 8}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-140, 54, -252}, 0, {-560, -216}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-120, 54, -252}, 0, {-480, -216}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-120, -2, -252}, 0, {-480, 8}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, -2, -252}, 0, {-560, 8}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-140, -2, 2}, 0, {-560, 8}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-120, -2, 2}, 0, {-480, 8}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-120, 54, 2}, 0, {-480, -216}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-140, 54, 2}, 0, {-560, -216}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{120, 54, 2}, 0, {480, 8}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 54, 2}, 0, {560, 8}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{140, 54, -252}, 0, {560, -1008}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{120, 54, -252}, 0, {480, -1008}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{120, -2, -252}, 0, {-1008, 8}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, -2, 2}, 0, {8, 8}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, 54, 2}, 0, {8, -216}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{120, 54, -252}, 0, {-1008, -216}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{140, 54, -252}, 0, {-1008, -216}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, 54, 2}, 0, {8, -216}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, -2, 2}, 0, {8, 8}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{140, -2, -252}, 0, {-1008, 8}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{120, 54, -252}, 0, {480, -216}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, 54, -252}, 0, {560, -216}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{140, -2, -252}, 0, {560, 8}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{120, -2, -252}, 0, {480, 8}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{120, -2, 2}, 0, {480, 8}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, -2, 2}, 0, {560, 8}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{140, 54, 2}, 0, {560, -216}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{120, 54, 2}, 0, {480, -216}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx couvercle_tresor_tri_1[] = {
	gsSPVertex(couvercle_tresor_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(couvercle_tresor_vtx_1 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(couvercle_tresor_vtx_1 + 32, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_couvercle_tresor_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_or, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(couvercle_tresor_lights),
	gsSPEndDisplayList(),
};

Gfx couvercle_tresor_dl[] = {
	gsSPDisplayList(mat_couvercle_tresor_0),
	gsSPDisplayList(couvercle_tresor_tri_0),
	gsSPDisplayList(mat_couvercle_tresor_1),
	gsSPDisplayList(couvercle_tresor_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
