const GeoLayout trappe_hall_g_geo[] = {
	GEO_CULLING_RADIUS(600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, trappe_hall_g_dl),
		GEO_DISPLAY_LIST(LAYER_ALPHA, trappe_hall_g_dl_decoupe),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
