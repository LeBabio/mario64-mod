const GeoLayout jeune_arbre_geo[] = {
	GEO_CULLING_RADIUS(1200),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, jeune_arbre_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
