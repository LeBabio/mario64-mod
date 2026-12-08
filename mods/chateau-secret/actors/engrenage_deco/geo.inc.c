const GeoLayout engrenage_deco_geo[] = {
	GEO_CULLING_RADIUS(700),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, engrenage_deco_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
