const GeoLayout plaque_tournante_geo[] = {
	GEO_CULLING_RADIUS(1000),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, plaque_tournante_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
