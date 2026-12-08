const GeoLayout grande_roue_geo[] = {
	GEO_CULLING_RADIUS(2400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, grande_roue_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
