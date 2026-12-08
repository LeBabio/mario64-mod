const GeoLayout toile_peinte_geo[] = {
	GEO_CULLING_RADIUS(900),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, toile_peinte_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
