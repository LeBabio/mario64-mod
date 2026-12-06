const GeoLayout planche_moulin_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, planche_moulin_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
