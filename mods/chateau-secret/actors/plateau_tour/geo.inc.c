const GeoLayout plateau_tour_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, plateau_tour_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
