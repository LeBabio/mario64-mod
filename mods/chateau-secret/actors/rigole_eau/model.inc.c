Lights1 rigole_eau_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx rigole_eau_vtx_0[12] = {
	{{{-50, 0, 500}, 0, {-200, 2000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 500}, 0, {200, 2000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 0}, 0, {200, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-50, 0, 0}, 0, {-200, 0}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-50, 0, 1000}, 0, {-200, 4000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 1000}, 0, {200, 4000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 500}, 0, {200, 2000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-50, 0, 500}, 0, {-200, 2000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-50, 0, 1350}, 0, {-200, 5400}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 1350}, 0, {200, 5400}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{50, 0, 1000}, 0, {200, 4000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-50, 0, 1000}, 0, {-200, 4000}, {0x00, 0x7F, 0x00, 0xFF}}},
};

Gfx rigole_eau_tri_0[] = {
	gsSPVertex(rigole_eau_vtx_0 + 0, 12, 0),
	gsSP1Triangle(0, 1, 2, 0),
	gsSP1Triangle(0, 2, 3, 0),
	gsSP1Triangle(4, 5, 6, 0),
	gsSP1Triangle(4, 6, 7, 0),
	gsSP1Triangle(8, 9, 10, 0),
	gsSP1Triangle(8, 10, 11, 0),
	gsSPEndDisplayList(),
};

Gfx mat_rigole_eau_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 150),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(texture_waterbox_water, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(rigole_eau_lights),
	gsSPEndDisplayList(),
};

Gfx rigole_eau_dl_eau[] = {
	gsSPDisplayList(mat_rigole_eau_0),
	gsSPDisplayList(rigole_eau_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
