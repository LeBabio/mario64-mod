const GeoLayout rigole_eau_geo[] = {
	GEO_CULLING_RADIUS(2000),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, rigole_eau_dl_eau),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
