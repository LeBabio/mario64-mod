const GeoLayout suspendu_soleil_geo[] = {
	GEO_CULLING_RADIUS(3500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, suspendu_soleil_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
