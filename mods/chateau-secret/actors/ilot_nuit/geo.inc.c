const GeoLayout ilot_nuit_geo[] = {
	GEO_CULLING_RADIUS(500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, ilot_nuit_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
