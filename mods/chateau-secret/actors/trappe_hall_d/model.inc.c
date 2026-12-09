Lights1 trappe_hall_d_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx trappe_hall_d_vtx_0[4] = {
	{{{-266, 0, 266}, 0, {991, 5896}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 0, 266}, 0, {2316, 5896}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 0, -266}, 0, {2316, 3241}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-266, 0, -266}, 0, {991, 3241}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx trappe_hall_d_tri_0[] = {
	gsSPVertex(trappe_hall_d_vtx_0 + 0, 4, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trappe_hall_d_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(inside_09004000, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trappe_hall_d_lights),
	gsSPEndDisplayList(),
};

Vtx trappe_hall_d_vtx_1[8] = {
	{{{-266, 2, 0}, 0, {990, 990}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 2, 0}, 0, {0, 990}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 2, -266}, 0, {0, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-266, 2, -266}, 0, {990, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-266, 2, 266}, 0, {990, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 2, 266}, 0, {0, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{0, 2, 0}, 0, {0, 990}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-266, 2, 0}, 0, {990, 990}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx trappe_hall_d_tri_1[] = {
	gsSPVertex(trappe_hall_d_vtx_1 + 0, 8, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSPEndDisplayList(),
};

Gfx mat_trappe_hall_d_1[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, TEXEL0, 0, ENVIRONMENT, 0, TEXEL0, 0, SHADE, 0, TEXEL0, 0, ENVIRONMENT, 0),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(inside_castle_seg7_texture_07000800, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(trappe_hall_d_lights),
	gsSPEndDisplayList(),
};

Gfx trappe_hall_d_dl[] = {
	gsSPDisplayList(mat_trappe_hall_d_0),
	gsSPDisplayList(trappe_hall_d_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};

Gfx trappe_hall_d_dl_decoupe[] = {
	gsSPDisplayList(mat_trappe_hall_d_1),
	gsSPDisplayList(trappe_hall_d_tri_1),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
