const GeoLayout marque_prise_geo[] = {
	GEO_CULLING_RADIUS(2500),
	GEO_OPEN_NODE(),
		GEO_DISPLAY_LIST(LAYER_OPAQUE, marque_prise_dl),
		GEO_DISPLAY_LIST(LAYER_TRANSPARENT, marque_prise_dl_eau),
	GEO_CLOSE_NODE(),
	GEO_END(),
};
