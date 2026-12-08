const GeoLayout girouette_geo[] = {
	GEO_CULLING_RADIUS(700),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, girouette_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
