const GeoLayout cheval_bois_geo[] = {
	GEO_CULLING_RADIUS(900),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, cheval_bois_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
