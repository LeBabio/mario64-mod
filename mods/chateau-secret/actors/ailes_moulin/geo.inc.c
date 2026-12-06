const GeoLayout ailes_moulin_geo[] = {
	GEO_CULLING_RADIUS(1400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, ailes_moulin_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
