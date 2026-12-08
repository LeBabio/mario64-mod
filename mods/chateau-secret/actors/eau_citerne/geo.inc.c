const GeoLayout eau_citerne_geo[] = {
	GEO_CULLING_RADIUS(12000),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, eau_citerne_dl_eau),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
