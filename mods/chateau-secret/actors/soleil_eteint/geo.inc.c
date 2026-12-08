const GeoLayout soleil_eteint_geo[] = {
	GEO_CULLING_RADIUS(1500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, soleil_eteint_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
