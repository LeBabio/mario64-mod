const GeoLayout trapeze_cordes_geo[] = {
	GEO_CULLING_RADIUS(1600),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, trapeze_cordes_dl),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
