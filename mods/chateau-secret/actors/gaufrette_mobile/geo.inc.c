const GeoLayout gaufrette_mobile_geo[] = {
	GEO_CULLING_RADIUS(400),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, gaufrette_mobile_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
