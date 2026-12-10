const GeoLayout couvercle_tresor_geo[] = {
	GEO_CULLING_RADIUS(500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, couvercle_tresor_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
