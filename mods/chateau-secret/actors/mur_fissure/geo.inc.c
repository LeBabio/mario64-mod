const GeoLayout mur_fissure_geo[] = {
	GEO_CULLING_RADIUS(700),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, mur_fissure_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
