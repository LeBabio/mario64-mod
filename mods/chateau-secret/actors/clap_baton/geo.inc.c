const GeoLayout clap_baton_geo[] = {
	GEO_CULLING_RADIUS(900),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, clap_baton_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
