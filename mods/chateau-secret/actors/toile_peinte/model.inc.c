Texture act_tableau_l_chef_0[] = {
#include "actors/toile_peinte/tableau_l_chef_0.rgba16.inc.c"
};

Texture act_tableau_l_chef_1[] = {
#include "actors/toile_peinte/tableau_l_chef_1.rgba16.inc.c"
};

Texture act_tableau_l_chef_2[] = {
#include "actors/toile_peinte/tableau_l_chef_2.rgba16.inc.c"
};

Texture act_tableau_l_chef_3[] = {
#include "actors/toile_peinte/tableau_l_chef_3.rgba16.inc.c"
};

Lights1 toile_peinte_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx toile_peinte_vtx_0[4] = {
	{{{0, 450, -400}, 0, {0, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, 0}, 0, {2048, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 900, 0}, 0, {2048, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 900, -400}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx toile_peinte_tri_0[] = {
	gsSPVertex(toile_peinte_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_toile_peinte_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_tableau_l_chef_0, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_CLAMP | G_TX_NOMIRROR, G_TX_CLAMP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(toile_peinte_lights),
	gsSPEndDisplayList(),
};

Vtx toile_peinte_vtx_1[4] = {
	{{{0, 450, 0}, 0, {0, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, 400}, 0, {2048, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 900, 400}, 0, {2048, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 900, 0}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx toile_peinte_tri_1[] = {
	gsSPVertex(toile_peinte_vtx_1 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_toile_peinte_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_tableau_l_chef_1, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_CLAMP | G_TX_NOMIRROR, G_TX_CLAMP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(toile_peinte_lights),
	gsSPEndDisplayList(),
};

Vtx toile_peinte_vtx_2[4] = {
	{{{0, 0, -400}, 0, {0, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 0}, 0, {2048, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, 0}, 0, {2048, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, -400}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx toile_peinte_tri_2[] = {
	gsSPVertex(toile_peinte_vtx_2 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_toile_peinte_2[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_tableau_l_chef_2, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_CLAMP | G_TX_NOMIRROR, G_TX_CLAMP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(toile_peinte_lights),
	gsSPEndDisplayList(),
};

Vtx toile_peinte_vtx_3[4] = {
	{{{0, 0, 0}, 0, {0, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 0, 400}, 0, {2048, 2048}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, 400}, 0, {2048, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{0, 450, 0}, 0, {0, 0}, {0x81, 0x00, 0x00, 0xFF}}},
};

Gfx toile_peinte_tri_3[] = {
	gsSPVertex(toile_peinte_vtx_3 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_toile_peinte_3[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_tableau_l_chef_3, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_CLAMP | G_TX_NOMIRROR, G_TX_CLAMP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(toile_peinte_lights),
	gsSPEndDisplayList(),
};

Gfx toile_peinte_dl[] = {
	gsSPDisplayList(mat_toile_peinte_0),
	gsSPDisplayList(toile_peinte_tri_0),
	gsSPDisplayList(mat_toile_peinte_1),
	gsSPDisplayList(toile_peinte_tri_1),
	gsSPDisplayList(mat_toile_peinte_2),
	gsSPDisplayList(toile_peinte_tri_2),
	gsSPDisplayList(mat_toile_peinte_3),
	gsSPDisplayList(toile_peinte_tri_3),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
