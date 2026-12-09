const GeoLayout voile_tableau_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, voile_tableau_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
