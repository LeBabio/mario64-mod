const GeoLayout arbre_cent_ans_geo[] = {
	GEO_CULLING_RADIUS(4200),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, arbre_cent_ans_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
