Texture act_f_bois_peint[] = {
#include "actors/nacelle/f_bois_peint.rgba16.inc.c"
};

Texture act_f_metal[] = {
#include "actors/nacelle/f_metal.rgba16.inc.c"
};

Texture act_f_toile_rouge[] = {
#include "actors/nacelle/f_toile_rouge.rgba16.inc.c"
};

Lights1 nacelle_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx nacelle_vtx_0[24] = {
	{{{-210, 0, 180}, 0, {-840, 720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{210, 0, 180}, 0, {840, 720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{210, 0, -180}, 0, {840, -720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-210, 0, -180}, 0, {-840, -720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-210, -40, -180}, 0, {-720, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, -40, 180}, 0, {720, 160}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, 0, 180}, 0, {720, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, 0, -180}, 0, {-720, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{210, 0, -180}, 0, {-720, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, 0, 180}, 0, {720, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, -40, 180}, 0, {720, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, -40, -180}, 0, {-720, 160}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-210, 0, -180}, 0, {-840, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{210, 0, -180}, 0, {840, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{210, -40, -180}, 0, {840, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-210, -40, -180}, 0, {-840, 160}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-210, -40, 180}, 0, {-840, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{210, -40, 180}, 0, {840, 160}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{210, 0, 180}, 0, {840, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-210, 0, 180}, 0, {-840, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-210, -40, -180}, 0, {-840, -720}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{210, -40, -180}, 0, {840, -720}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{210, -40, 180}, 0, {840, 720}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-210, -40, 180}, 0, {-840, 720}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx nacelle_tri_0[] = {
	gsSPVertex(nacelle_vtx_0 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(nacelle_vtx_0 + 16, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_nacelle_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_bois_peint, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(nacelle_lights),
	gsSPEndDisplayList(),
};

Vtx nacelle_vtx_1[20] = {
	{{{-210, 160, -150}, 0, {-840, -600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{210, 160, -150}, 0, {840, -600}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{210, 160, -180}, 0, {840, -720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-210, 160, -180}, 0, {-840, -720}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-210, 0, -180}, 0, {-720, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, 0, -150}, 0, {-600, 0}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, 160, -150}, 0, {-600, -640}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-210, 160, -180}, 0, {-720, -640}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{210, 160, -180}, 0, {-720, -640}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, 160, -150}, 0, {-600, -640}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, 0, -150}, 0, {-600, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{210, 0, -180}, 0, {-720, 0}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-210, 160, -180}, 0, {-840, -640}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{210, 160, -180}, 0, {840, -640}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{210, 0, -180}, 0, {840, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-210, 0, -180}, 0, {-840, 0}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-210, 0, -150}, 0, {-840, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{210, 0, -150}, 0, {840, 0}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{210, 160, -150}, 0, {840, -640}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-210, 160, -150}, 0, {-840, -640}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx nacelle_tri_1[] = {
	gsSPVertex(nacelle_vtx_1 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(nacelle_vtx_1 + 16, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_nacelle_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_toile_rouge, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(nacelle_lights),
	gsSPEndDisplayList(),
};

Vtx nacelle_vtx_2[40] = {
	{{{-12, 400, 12}, 0, {-48, 48}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{12, 400, 12}, 0, {48, 48}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{12, 400, -12}, 0, {48, -48}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-12, 400, -12}, 0, {-48, -48}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-12, 160, -12}, 0, {-48, -640}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-12, 160, 12}, 0, {48, -640}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-12, 400, 12}, 0, {48, -1600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-12, 400, -12}, 0, {-48, -1600}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{12, 400, -12}, 0, {-48, -1600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{12, 400, 12}, 0, {48, -1600}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{12, 160, 12}, 0, {48, -640}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{12, 160, -12}, 0, {-48, -640}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-12, 400, -12}, 0, {-48, -1600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{12, 400, -12}, 0, {48, -1600}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{12, 160, -12}, 0, {48, -640}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-12, 160, -12}, 0, {-48, -640}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-12, 160, 12}, 0, {-48, -640}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{12, 160, 12}, 0, {48, -640}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{12, 400, 12}, 0, {48, -1600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-12, 400, 12}, 0, {-48, -1600}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-230, 420, 20}, 0, {-920, 80}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{230, 420, 20}, 0, {920, 80}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{230, 420, -20}, 0, {920, -80}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-230, 420, -20}, 0, {-920, -80}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-230, 380, -20}, 0, {-80, -1520}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-230, 380, 20}, 0, {80, -1520}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-230, 420, 20}, 0, {80, -1680}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{-230, 420, -20}, 0, {-80, -1680}, {0x81, 0x00, 0x00, 0xFF}}},
	{{{230, 420, -20}, 0, {-80, -1680}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{230, 420, 20}, 0, {80, -1680}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{230, 380, 20}, 0, {80, -1520}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{230, 380, -20}, 0, {-80, -1520}, {0x7F, 0x00, 0x00, 0xFF}}},
	{{{-230, 420, -20}, 0, {-920, -1680}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{230, 420, -20}, 0, {920, -1680}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{230, 380, -20}, 0, {920, -1520}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-230, 380, -20}, 0, {-920, -1520}, {0x00, 0x00, 0x81, 0xFF}}},
	{{{-230, 380, 20}, 0, {-920, -1520}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{230, 380, 20}, 0, {920, -1520}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{230, 420, 20}, 0, {920, -1680}, {0x00, 0x00, 0x7F, 0xFF}}},
	{{{-230, 420, 20}, 0, {-920, -1680}, {0x00, 0x00, 0x7F, 0xFF}}},
};

Gfx nacelle_tri_2[] = {
	gsSPVertex(nacelle_vtx_2 + 0, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(nacelle_vtx_2 + 16, 16, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSP1Triangle(12, 13, 14, 0),
	gsSP1Triangle(12, 14, 15, 0),
	gsSPVertex(nacelle_vtx_2 + 32, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_nacelle_2[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(act_f_metal, G_IM_FMT_RGBA, G_IM_SIZ_16b, 64, 64, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 6, 6, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(nacelle_lights),
	gsSPEndDisplayList(),
};

Gfx nacelle_dl[] = {
	gsSPDisplayList(mat_nacelle_0),
	gsSPDisplayList(nacelle_tri_0),
	gsSPDisplayList(mat_nacelle_1),
	gsSPDisplayList(nacelle_tri_1),
	gsSPDisplayList(mat_nacelle_2),
	gsSPDisplayList(nacelle_tri_2),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
