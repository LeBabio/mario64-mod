const GeoLayout arc_en_ciel_geo[] = {
	GEO_CULLING_RADIUS(3000),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, arc_en_ciel_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
