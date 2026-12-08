Texture act_f_toile_bleue[] = {
#include "actors/cheval_bois/f_toile_bleue.rgba16.inc.c"
};

Texture act_r_pied[] = {
#include "actors/cheval_bois/r_pied.rgba16.inc.c"
};

Lights1 cheval_bois_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx cheval_bois_vtx_0[24] = {
	{{{-80, 0, 170}, 0, {-320, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{80, 0, 170}, 0, {320, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{80, 0, -170}, 0, {320, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-80, 0, -170}, 0, {-320, -680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-80, -50, -170}, 0, {-680, 200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-80, -50, 170}, 0, {680, 200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-80, 0, 170}, 0, {680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-80, 0, -170}, 0, {-680, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{80, 0, -170}, 0, {-680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{80, 0, 170}, 0, {680, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{80, -50, 170}, 0, {680, 200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{80, -50, -170}, 0, {-680, 200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-80, 0, -170}, 0, {-320, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{80, 0, -170}, 0, {320, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{80, -50, -170}, 0, {320, 200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-80, -50, -170}, 0, {-320, 200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-80, -50, 170}, 0, {-320, 200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{80, -50, 170}, 0, {320, 200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{80, 0, 170}, 0, {320, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-80, 0, 170}, 0, {-320, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-80, -50, -170}, 0, {-320, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{80, -50, -170}, 0, {320, -680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{80, -50, 170}, 0, {320, 680}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-80, -50, 170}, 0, {-320, 680}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx cheval_bois_tri_0[] = {
	gsSPVertex(cheval_bois_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(cheval_bois_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_cheval_bois_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_toile_bleue, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(cheval_bois_lights),
	gsSPEndDisplayList(),
};

Vtx cheval_bois_vtx_1[40] = {
	{{{-70, -50, 200}, 0, {-280, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{70, -50, 200}, 0, {280, 800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{70, -50, -200}, 0, {280, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-70, -50, -200}, 0, {-280, -800}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-70, -200, -200}, 0, {-800, 800}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, -200, 200}, 0, {800, 800}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, -50, 200}, 0, {800, 200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-70, -50, -200}, 0, {-800, 200}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{70, -50, -200}, 0, {-800, 200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{70, -50, 200}, 0, {800, 200}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{70, -200, 200}, 0, {800, 800}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{70, -200, -200}, 0, {-800, 800}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-70, -50, -200}, 0, {-280, 200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{70, -50, -200}, 0, {280, 200}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{70, -200, -200}, 0, {280, 800}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-70, -200, -200}, 0, {-280, 800}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-70, -200, 200}, 0, {-280, 800}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{70, -200, 200}, 0, {280, 800}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{70, -50, 200}, 0, {280, 200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-70, -50, 200}, 0, {-280, 200}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-60, 150, 290}, 0, {-240, 1160}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{60, 150, 290}, 0, {240, 1160}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{60, 150, 170}, 0, {240, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-60, 150, 170}, 0, {-240, 680}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-60, -60, 170}, 0, {680, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-60, -60, 290}, 0, {1160, 240}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-60, 150, 290}, 0, {1160, -600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-60, 150, 170}, 0, {680, -600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{60, 150, 170}, 0, {680, -600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, 150, 290}, 0, {1160, -600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, -60, 290}, 0, {1160, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{60, -60, 170}, 0, {680, 240}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-60, 150, 170}, 0, {-240, -600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{60, 150, 170}, 0, {240, -600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{60, -60, 170}, 0, {240, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-60, -60, 170}, 0, {-240, 240}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-60, -60, 290}, 0, {-240, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{60, -60, 290}, 0, {240, 240}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{60, 150, 290}, 0, {240, -600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-60, 150, 290}, 0, {-240, -600}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx cheval_bois_tri_1[] = {
	gsSPVertex(cheval_bois_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(cheval_bois_vtx_1 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(cheval_bois_vtx_1 + 32, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_cheval_bois_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_r_pied, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(cheval_bois_lights),
	gsSPEndDisplayList(),
};

Gfx cheval_bois_dl[] = {
	gsSPDisplayList(mat_cheval_bois_0),
	gsSPDisplayList(cheval_bois_tri_0),
	gsSPDisplayList(mat_cheval_bois_1),
	gsSPDisplayList(cheval_bois_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
