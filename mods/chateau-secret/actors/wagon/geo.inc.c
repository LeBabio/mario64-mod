const GeoLayout wagon_geo[] = {
	GEO_CULLING_RADIUS(600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, wagon_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
