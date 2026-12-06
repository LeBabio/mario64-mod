const GeoLayout barriere_portail_geo[] = {
	GEO_CULLING_RADIUS(500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, barriere_portail_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
