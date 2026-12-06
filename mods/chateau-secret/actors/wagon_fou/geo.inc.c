const GeoLayout wagon_fou_geo[] = {
	GEO_CULLING_RADIUS(700),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, wagon_fou_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
