const GeoLayout livre_or_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, livre_or_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
