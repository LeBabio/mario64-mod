const GeoLayout nuage_mobile_geo[] = {
	GEO_CULLING_RADIUS(600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, nuage_mobile_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
