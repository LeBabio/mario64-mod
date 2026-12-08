const GeoLayout manege_geo[] = {
	GEO_CULLING_RADIUS(1800),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, manege_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
