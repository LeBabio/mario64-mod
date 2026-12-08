Lights1 eau_citerne_lights = gdSPDefLights1(
	0x80, 0x80, 0x80,
	0xFF, 0xFF, 0xFF, 0x28, 0x28, 0x28);

Vtx eau_citerne_vtx_0[16] = {
	{{{-1800, 0, -7500}, 0, {992, 8912}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1800, 0, -7500}, 0, {15392, 8912}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1800, 0, -9500}, 0, {15392, 912}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1800, 0, -9500}, 0, {992, 912}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1800, 0, -6000}, 0, {-7200, -24000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1800, 0, -6000}, 0, {7200, -24000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{1800, 0, -7500}, 0, {7200, -30000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1800, 0, -7500}, 0, {-7200, -30000}, {0x00, 0x7F, 0x00, 0xFF}}},
	{{{-1800, 0, -9500}, 0, {992, 912}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1800, 0, -9500}, 0, {15392, 912}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1800, 0, -7500}, 0, {15392, 8912}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-1800, 0, -7500}, 0, {992, 8912}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-1800, 0, -7500}, 0, {-7200, -30000}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1800, 0, -7500}, 0, {7200, -30000}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{1800, 0, -6000}, 0, {7200, -24000}, {0x00, 0x81, 0x00, 0xFF}}},
	{{{-1800, 0, -6000}, 0, {-7200, -24000}, {0x00, 0x81, 0x00, 0xFF}}},
};

Gfx eau_citerne_tri_0[] = {
	gsSPVertex(eau_citerne_vtx_0 + 0, 16, 0),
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

Gfx mat_eau_citerne_0[] = {
	gsDPPipeSync(),
	gsDPSetCombineLERP(TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT, TEXEL0, 0, SHADE, 0, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 150),
	gsSPTexture(65535, 65535, 0, 0, 1),
	gsDPLoadTextureBlock(texture_waterbox_water, G_IM_FMT_RGBA, G_IM_SIZ_16b, 32, 32, 0, G_TX_WRAP | G_TX_NOMIRROR, G_TX_WRAP | G_TX_NOMIRROR, 5, 5, G_TX_NOLOD, G_TX_NOLOD),
	gsSPSetLights1(eau_citerne_lights),
	gsSPEndDisplayList(),
};

Gfx eau_citerne_dl_eau[] = {
	gsSPDisplayList(mat_eau_citerne_0),
	gsSPDisplayList(eau_citerne_tri_0),
	gsDPPipeSync(),
	gsSPTexture(65535, 65535, 0, 0, 0),
	gsDPSetCombineLERP(0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT, 0, 0, 0, SHADE, 0, 0, 0, ENVIRONMENT),
	gsDPSetEnvColor(255, 255, 255, 255),
	gsSPEndDisplayList(),
};
