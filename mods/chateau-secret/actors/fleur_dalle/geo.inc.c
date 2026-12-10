const GeoLayout fleur_dalle_geo[] = {
	GEO_CULLING_RADIUS(200),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, fleur_dalle_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
