const GeoLayout bouton_ciel_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, bouton_ciel_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
