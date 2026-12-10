const GeoLayout vanne_roue_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, vanne_roue_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
