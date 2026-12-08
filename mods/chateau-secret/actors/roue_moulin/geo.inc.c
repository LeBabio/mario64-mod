const GeoLayout roue_moulin_geo[] = {
	GEO_CULLING_RADIUS(1300),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, roue_moulin_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
