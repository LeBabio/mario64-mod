const GeoLayout graine_or_geo[] = {
	GEO_CULLING_RADIUS(300),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, graine_or_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
